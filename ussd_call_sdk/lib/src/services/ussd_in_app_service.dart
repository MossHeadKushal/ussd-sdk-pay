import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/sim_card_info.dart';

/// Function signature for executing in-app USSD calls.
typedef SendUssdFn = Future<UssdInAppExecutionResult> Function({
  required String code,
  int? subscriptionId,
});

/// Function signature for querying active SIM cards.
typedef GetSimCardsFn = Future<List<SimCardInfo>> Function();

/// Function signature for permission queries.
typedef CheckPermissionFn = Future<bool> Function();

/// Result from native in-app USSD execution.
class UssdInAppExecutionResult {
  final bool success;
  final String? response;
  final String? reason;
  final int? failureCode;
  final String? message;

  const UssdInAppExecutionResult({
    required this.success,
    this.response,
    this.reason,
    this.failureCode,
    this.message,
  });

  factory UssdInAppExecutionResult.fromMap(Map<dynamic, dynamic> map) {
    final status = map['status'] as String?;
    final isSuccess = status == 'success';
    return UssdInAppExecutionResult(
      success: isSuccess,
      response: map['response'] as String?,
      reason: map['reason'] as String?,
      failureCode: (map['failureCode'] as num?)?.toInt(),
      message: map['message'] as String?,
    );
  }
}

/// Service managing direct in-app USSD execution on supported platforms (Android).
class UssdInAppService {
  final MethodChannel _channel;
  final TargetPlatform? _targetPlatform;

  final SendUssdFn? _customSendUssd;
  final SendUssdFn? _customMakeDirectCall;
  final GetSimCardsFn? _customGetSimCards;
  final CheckPermissionFn? _customHasPermission;
  final CheckPermissionFn? _customRequestPermission;
  final CheckPermissionFn? _customIsSupported;

  static const MethodChannel _defaultChannel =
      MethodChannel('com.sdk.ussd_call_sdk/ussd');

  const UssdInAppService({
    MethodChannel channel = _defaultChannel,
    TargetPlatform? targetPlatform,
    SendUssdFn? sendUssd,
    SendUssdFn? makeDirectCall,
    GetSimCardsFn? getSimCards,
    CheckPermissionFn? hasPermission,
    CheckPermissionFn? requestPermission,
    CheckPermissionFn? isSupported,
  })  : _channel = channel,
        _targetPlatform = targetPlatform,
        _customSendUssd = sendUssd,
        _customMakeDirectCall = makeDirectCall,
        _customGetSimCards = getSimCards,
        _customHasPermission = hasPermission,
        _customRequestPermission = requestPermission,
        _customIsSupported = isSupported;

  /// Returns true if the current runtime platform is Android.
  bool get isAndroid {
    final platform = _targetPlatform ?? defaultTargetPlatform;
    return platform == TargetPlatform.android;
  }

  /// Returns true if the current runtime platform is iOS (Apple).
  bool get isIOS {
    final platform = _targetPlatform ?? defaultTargetPlatform;
    return platform == TargetPlatform.iOS;
  }

  /// Checks if in-app USSD execution is supported by the device (Android 8.0+ / API 26+).
  Future<bool> isSupported() async {
    if (_customIsSupported != null) return _customIsSupported();
    if (!isAndroid) return false;
    try {
      final supported = await _channel
          .invokeMethod<bool>('isSupported')
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      return supported ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Checks if the application has the necessary `CALL_PHONE` runtime permission.
  Future<bool> hasPermission() async {
    if (_customHasPermission != null) return _customHasPermission();
    if (!isAndroid) return false;
    try {
      final hasPerm = await _channel
          .invokeMethod<bool>('hasPermission')
          .timeout(const Duration(seconds: 2), onTimeout: () => false);
      return hasPerm ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Requests the `CALL_PHONE` runtime permission from the user.
  Future<bool> requestPermission() async {
    if (_customRequestPermission != null) return _customRequestPermission();
    if (!isAndroid) return false;
    try {
      final granted = await _channel
          .invokeMethod<bool>('requestPermission')
          .timeout(const Duration(seconds: 10), onTimeout: () => false);
      return granted ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Retrieves the list of active SIM cards detected on the device.
  Future<List<SimCardInfo>> getSimCards() async {
    if (_customGetSimCards != null) return _customGetSimCards();
    if (!isAndroid) return const [];
    try {
      final result = await _channel
          .invokeListMethod<dynamic>('getSimCards')
          .timeout(const Duration(seconds: 2), onTimeout: () => null);
      if (result == null) return const [];
      return result
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => SimCardInfo.fromMap(m))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Executes the given [code] directly inside the app session.
  ///
  /// Optionally routes via a specific [subscriptionId] for multi-SIM Android devices.
  Future<UssdInAppExecutionResult> sendUssd({
    required String code,
    int? subscriptionId,
  }) async {
    if (_customSendUssd != null) {
      return _customSendUssd(code: code, subscriptionId: subscriptionId);
    }

    if (!isAndroid) {
      return const UssdInAppExecutionResult(
        success: false,
        reason: 'PLATFORM_NOT_SUPPORTED',
        message: 'In-app USSD execution is only supported on Android devices.',
      );
    }

    try {
      final result = await _channel
          .invokeMapMethod<dynamic, dynamic>(
            'sendUssd',
            {
              'code': code,
              if (subscriptionId != null) 'subscriptionId': subscriptionId,
            },
          )
          .timeout(
            const Duration(seconds: 30),
            onTimeout: () => {
              'status': 'failed',
              'reason': 'TIMEOUT',
              'message': 'USSD request timed out waiting for network response.',
            },
          );

      if (result == null) {
        return const UssdInAppExecutionResult(
          success: false,
          reason: 'NO_RESPONSE',
          message: 'Native USSD execution returned null result.',
        );
      }

      return UssdInAppExecutionResult.fromMap(result);
    } on PlatformException catch (e) {
      return UssdInAppExecutionResult(
        success: false,
        reason: e.code,
        message: e.message ?? e.toString(),
      );
    } catch (e) {
      return UssdInAppExecutionResult(
        success: false,
        reason: 'UNEXPECTED_ERROR',
        message: e.toString(),
      );
    }
  }

  /// Places a direct phone call on Android via [Intent.ACTION_CALL] without opening the dialer keypad.
  Future<UssdInAppExecutionResult> makeDirectCall({
    required String code,
    int? subscriptionId,
  }) async {
    if (_customMakeDirectCall != null) {
      return _customMakeDirectCall(code: code, subscriptionId: subscriptionId);
    }

    if (!isAndroid) {
      return const UssdInAppExecutionResult(
        success: false,
        reason: 'PLATFORM_NOT_SUPPORTED',
        message: 'Direct phone call execution is only supported on Android devices.',
      );
    }

    try {
      final result = await _channel
          .invokeMapMethod<dynamic, dynamic>(
            'makeDirectCall',
            {
              'code': code,
              if (subscriptionId != null) 'subscriptionId': subscriptionId,
            },
          )
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () => {
              'status': 'failed',
              'reason': 'TIMEOUT',
              'message': 'Direct call request timed out.',
            },
          );

      if (result == null) {
        return const UssdInAppExecutionResult(
          success: false,
          reason: 'NO_RESPONSE',
          message: 'Direct call returned null result.',
        );
      }

      return UssdInAppExecutionResult.fromMap(result);
    } on PlatformException catch (e) {
      return UssdInAppExecutionResult(
        success: false,
        reason: e.code,
        message: e.message ?? e.toString(),
      );
    } catch (e) {
      return UssdInAppExecutionResult(
        success: false,
        reason: 'UNEXPECTED_ERROR',
        message: e.toString(),
      );
    }
  }
}
