import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../exceptions/ussd_sdk_exception.dart';
import '../models/ussd_result.dart';

/// Function signature for URL launching, matching [launchUrl].
typedef UrlLauncherFn = Future<bool> Function(
  Uri url, {
  LaunchMode mode,
  WebViewConfiguration webViewConfiguration,
  String? webOnlyWindowName,
});

/// Function signature for checking URL support, matching [canLaunchUrl].
typedef CanLaunchUrlFn = Future<bool> Function(Uri url);

/// Service responsible for launching the native phone dialer with a USSD string.
///
/// Ensures the USSD code is properly encoded, launches using `tel:` scheme
/// without auto-calling, and handles unsupported devices gracefully.
class UssdDialer {
  final UrlLauncherFn _launchUrl;
  final CanLaunchUrlFn _canLaunchUrl;

  /// Creates a [UssdDialer] instance.
  ///
  /// Can be provided with custom [_launchUrl] and [_canLaunchUrl] functions
  /// for unit testing and platform abstraction.
  const UssdDialer({
    UrlLauncherFn launchUrl = launchUrl,
    CanLaunchUrlFn canLaunchUrl = canLaunchUrl,
  })  : _launchUrl = launchUrl,
        _canLaunchUrl = canLaunchUrl;

  /// Encodes a USSD string into a valid `tel:` [Uri].
  ///
  /// In RFC 3986 URI specifications, `#` acts as the fragment delimiter.
  /// If a raw `#` is passed in a `tel:` URI, standard parsers treat it as
  /// a fragment identifier and strip it from the dialer intent.
  /// Replacing `#` with `%23` preserves the terminating `#` in the native dialer.
  static Uri createTelUri(String ussdCode) {
    if (ussdCode.isEmpty) {
      throw const UssdDialerException('Cannot create dialer URI for empty USSD code.');
    }
    // Encode '#' as '%23' so platform dialers correctly receive the USSD hash symbol.
    final encodedCode = ussdCode.replaceAll('#', '%23');
    return Uri.parse('tel:$encodedCode');
  }

  /// Launches the native phone dialer with the given [ussdCode].
  ///
  /// Does NOT initiate a phone call automatically; hands off to the native dialer
  /// where the user must explicitly press the call button.
  ///
  /// Returns [UssdResult.dialerOpened] on success or [UssdResult.failed] on failure.
  Future<UssdResult> launchDialer(
    String ussdCode, {
    bool isFallback = false,
  }) async {
    try {
      final uri = createTelUri(ussdCode);

      final canLaunch = await _canLaunchUrl(uri);
      if (!canLaunch) {
        return UssdResult.failed(
          message: 'Unable to open phone dialer. This device or environment does not support telephony.',
          errorMessage: 'Device reported canLaunchUrl=false for tel URI.',
        );
      }

      final launched = await _launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (launched) {
        return UssdResult.dialerOpened(isFallbackToDialer: isFallback);
      } else {
        return UssdResult.failed(
          message: 'Failed to launch native phone dialer.',
          errorMessage: 'System reported launchUrl=false.',
        );
      }
    } on UssdSdkException catch (e) {
      return UssdResult.failed(
        message: e.message,
        errorMessage: e.toString(),
        error: e,
      );
    } catch (e, stackTrace) {
      debugPrint('UssdDialer error: $e\n$stackTrace');
      return UssdResult.failed(
        message: 'An unexpected error occurred while launching the dialer.',
        errorMessage: e.toString(),
        error: e,
      );
    }
  }
}
