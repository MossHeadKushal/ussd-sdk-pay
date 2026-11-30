library;

import 'package:flutter/material.dart';

import 'src/config/ussd_dialog_style.dart';
import 'src/config/ussd_execution_mode.dart';
import 'src/config/ussd_format.dart';
import 'src/exceptions/ussd_sdk_exception.dart';
import 'src/models/sim_card_info.dart';
import 'src/models/ussd_payment_request.dart';
import 'src/models/ussd_result.dart';
import 'src/services/ussd_code_builder.dart';
import 'src/services/ussd_dialer.dart';
import 'src/services/ussd_in_app_service.dart';
import 'src/ui/ussd_confirmation_dialog.dart';

export 'src/config/ussd_dialog_style.dart';
export 'src/config/ussd_execution_mode.dart';
export 'src/config/ussd_format.dart';
export 'src/exceptions/ussd_sdk_exception.dart';
export 'src/models/sim_card_info.dart';
export 'src/models/ussd_payment_request.dart';
export 'src/models/ussd_result.dart';
export 'src/services/ussd_code_builder.dart';
export 'src/services/ussd_dialer.dart';
export 'src/services/ussd_in_app_service.dart';
export 'src/ui/ussd_confirmation_dialog.dart';

/// Main entry point for the USSD Calling SDK.
///
/// Provides a unified API to validate requests, show confirmation screens,
/// construct USSD code strings, and execute USSD based on the client device platform:
/// - **Android**: Automatically executes directly inside the app session or places
///   a direct call on the device without opening the phone dialer keypad.
/// - **iOS (Apple)**: Automatically launches the native phone dialer (`tel:` URI)
///   to conform with Apple's telephony and security sandbox policies.
class UssdCallSdk {
  UssdCallSdk._();

  static const UssdCodeBuilder _defaultCodeBuilder = UssdCodeBuilder();
  static const UssdDialer _defaultDialer = UssdDialer();
  static const UssdInAppService _defaultInAppService = UssdInAppService();

  /// Displays the payment confirmation dialog and executes the USSD request.
  ///
  /// Automatically detects device operating system:
  /// - On Android: Prompts user with confirmation (and SIM card selector if multi-SIM)
  ///   and executes the USSD code directly from the app.
  /// - On iOS (Apple): Prompts user and hands off to the native phone dialer.
  static Future<UssdResult> showCallConfirmation({
    required BuildContext context,
    required UssdPaymentRequest request,
    UssdFormat format = UssdFormat.withSeparator,
    UssdExecutionMode executionMode = UssdExecutionMode.auto,
    UssdDialogStyle dialogStyle = UssdDialogStyle.actionSheet,
    int? subscriptionId,
    bool fallbackToDialer = true,
    UssdCodeBuilder codeBuilder = _defaultCodeBuilder,
    UssdDialer dialer = _defaultDialer,
    UssdInAppService inAppService = _defaultInAppService,
    String dialogTitle = 'Payment Confirmation',
  }) async {
    // 1. Validate request and generate USSD code
    String ussdCode;
    try {
      ussdCode = codeBuilder.build(request: request, format: format);
    } on UssdValidationException catch (e) {
      return UssdResult.failed(
        message: e.message,
        errorMessage: e.toString(),
        error: e,
      );
    } catch (e) {
      return UssdResult.failed(
        message: 'Failed to construct USSD code: $e',
        errorMessage: e.toString(),
        error: e,
      );
    }

    // 2. Platform detection and SIM query
    final isAndroid = inAppService.isAndroid;
    final isIOS = inAppService.isIOS;

    final shouldAttemptInApp =
        (executionMode == UssdExecutionMode.inAppOnly) ||
        (executionMode == UssdExecutionMode.auto && isAndroid);

    List<SimCardInfo> availableSims = const [];
    if (shouldAttemptInApp && subscriptionId == null) {
      try {
        availableSims = await inAppService.getSimCards();
      } catch (_) {
        availableSims = const [];
      }
    }

    int? selectedSubscriptionId = subscriptionId ??
        (availableSims.isNotEmpty ? availableSims.first.subscriptionId : null);

    final executionHint = shouldAttemptInApp
        ? 'Direct execution in app (Android)'
        : (isIOS ? 'Will prompt in Apple dialer' : 'Will open phone dialer');

    // 3. Display confirmation dialog
    if (!context.mounted) {
      return UssdResult.failed(
        message: 'Context is no longer mounted.',
        errorMessage: 'Invalid BuildContext',
      );
    }

    final confirmed = await UssdConfirmationDialog.show(
      context: context,
      request: request,
      ussdCode: ussdCode,
      dialogStyle: dialogStyle,
      title: dialogTitle,
      availableSims: availableSims,
      initialSelectedSim: availableSims.isNotEmpty ? availableSims.first : null,
      executionHint: executionHint,
      onSimSelected: (sim) {
        if (sim != null) {
          selectedSubscriptionId = sim.subscriptionId;
        }
      },
    );

    if (confirmed != true) {
      return UssdResult.cancelled();
    }

    // 4. Execute USSD
    return executeUssd(
      ussdCode: ussdCode,
      executionMode: executionMode,
      subscriptionId: selectedSubscriptionId,
      fallbackToDialer: fallbackToDialer,
      dialer: dialer,
      inAppService: inAppService,
    );
  }

  /// Builds and returns the USSD string without displaying the UI.
  ///
  /// Throws [UssdValidationException] if input validation fails.
  static String buildUssdCode({
    required UssdPaymentRequest request,
    UssdFormat format = UssdFormat.withSeparator,
    UssdCodeBuilder codeBuilder = _defaultCodeBuilder,
  }) {
    return codeBuilder.build(request: request, format: format);
  }

  /// Directly executes the USSD code without displaying the SDK confirmation dialog.
  ///
  /// Automatically branches based on [executionMode]:
  /// - On Android: Calls direct in-app USSD or direct call without dialer keypad.
  /// - On iOS (Apple): Hands off to the native phone dialer.
  static Future<UssdResult> executeUssd({
    required String ussdCode,
    UssdExecutionMode executionMode = UssdExecutionMode.auto,
    int? subscriptionId,
    bool fallbackToDialer = true,
    UssdDialer dialer = _defaultDialer,
    UssdInAppService inAppService = _defaultInAppService,
  }) async {
    final isAndroid = inAppService.isAndroid;
    final shouldAttemptInApp =
        (executionMode == UssdExecutionMode.inAppOnly) ||
        (executionMode == UssdExecutionMode.auto && isAndroid);

    if (shouldAttemptInApp) {
      // 1. Check & request permission
      final hasPerm = await inAppService.hasPermission();
      if (!hasPerm) {
        final granted = await inAppService.requestPermission();
        if (!granted) {
          if (fallbackToDialer && executionMode == UssdExecutionMode.auto) {
            final dialerResult =
                await dialer.launchDialer(ussdCode, isFallback: true);
            if (dialerResult.isDialerOpened) {
              return UssdResult.dialerOpened(
                isFallbackToDialer: true,
                message:
                    'CALL_PHONE permission was denied for direct execution. Native dialer was opened instead.',
              );
            }
            return dialerResult;
          }
          return UssdResult.failed(
            message: 'CALL_PHONE permission was denied for direct in-app USSD.',
            errorMessage: 'Permission denied.',
          );
        }
      }

      // 2. Try background USSD execution first
      final inAppResult = await inAppService.sendUssd(
        code: ussdCode,
        subscriptionId: subscriptionId,
      );

      if (inAppResult.success) {
        return UssdResult.inAppExecuted(
          response: inAppResult.response ?? '',
        );
      }

      // 3. If carrier rejects sendUssdRequest (e.g. USSD_RETURN_FAILURE),
      // execute a DIRECT CALL via ACTION_CALL on Android so it initiates
      // the call directly on the phone without opening the dialer keypad!
      final directCallResult = await inAppService.makeDirectCall(
        code: ussdCode,
        subscriptionId: subscriptionId,
      );

      if (directCallResult.success) {
        return UssdResult.directCallInitiated(
          message: 'USSD call initiated directly from the app.',
        );
      }

      // 4. Fallback to dialer keypad if direct call failed and fallback enabled
      if (fallbackToDialer && executionMode == UssdExecutionMode.auto) {
        final dialerResult =
            await dialer.launchDialer(ussdCode, isFallback: true);
        if (dialerResult.isDialerOpened) {
          return UssdResult.dialerOpened(
            isFallbackToDialer: true,
            message:
                'Direct call failed (${directCallResult.message ?? inAppResult.message}). Native phone dialer opened instead.',
          );
        }
        return dialerResult;
      }

      return UssdResult.failed(
        message: directCallResult.message ?? inAppResult.message ?? 'Direct USSD execution failed.',
        errorMessage: directCallResult.reason ?? inAppResult.reason,
      );
    }

    // iOS or dialerOnly mode
    return dialer.launchDialer(ussdCode);
  }

  /// Legacy helper to launch dialer directly without dialog.
  ///
  /// Deprecated in favor of [executeUssd].
  static Future<UssdResult> dial({
    required String ussdCode,
    UssdDialer dialer = _defaultDialer,
  }) {
    return dialer.launchDialer(ussdCode);
  }
}
