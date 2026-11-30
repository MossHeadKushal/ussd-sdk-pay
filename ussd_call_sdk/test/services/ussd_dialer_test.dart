import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  group('UssdDialer', () {
    test('createTelUri - percent-encodes # as %23 to preserve USSD termination', () {
      const code = '*3114*4*1234567890123456*10000#';
      final uri = UssdDialer.createTelUri(code);

      expect(uri.scheme, equals('tel'));
      expect(uri.toString(), equals('tel:*3114*4*1234567890123456*10000%23'));
      // Note: URI fragments must NOT be set, otherwise dialer drops the '#'
      expect(uri.fragment, isEmpty);
    });

    test('createTelUri - throws when USSD code is empty', () {
      expect(
        () => UssdDialer.createTelUri(''),
        throwsA(isA<UssdDialerException>()),
      );
    });

    test('launchDialer - successfully opens dialer with external application mode', () async {
      Uri? capturedUri;
      LaunchMode? capturedMode;

      final dialer = UssdDialer(
        canLaunchUrl: (uri) async => true,
        launchUrl: (uri, {mode = LaunchMode.platformDefault, webViewConfiguration = const WebViewConfiguration(), webOnlyWindowName}) async {
          capturedUri = uri;
          capturedMode = mode;
          return true;
        },
      );

      final result = await dialer.launchDialer('*3114*4*1234567890123456*10000#');

      expect(result.status, equals(UssdResultStatus.dialerOpened));
      expect(result.isDialerOpened, isTrue);
      expect(capturedUri?.toString(), equals('tel:*3114*4*1234567890123456*10000%23'));
      expect(capturedMode, equals(LaunchMode.externalApplication));
    });

    test('launchDialer - handles unsupported telephony environment (canLaunchUrl=false)', () async {
      final dialer = UssdDialer(
        canLaunchUrl: (uri) async => false,
        launchUrl: (uri, {mode = LaunchMode.platformDefault, webViewConfiguration = const WebViewConfiguration(), webOnlyWindowName}) async => true,
      );

      final result = await dialer.launchDialer('*3114*4*1234567890123456*10000#');

      expect(result.status, equals(UssdResultStatus.failed));
      expect(result.isFailed, isTrue);
      expect(result.errorMessage, contains('canLaunchUrl=false'));
    });

    test('launchDialer - handles launchUrl failure (launchUrl=false)', () async {
      final dialer = UssdDialer(
        canLaunchUrl: (uri) async => true,
        launchUrl: (uri, {mode = LaunchMode.platformDefault, webViewConfiguration = const WebViewConfiguration(), webOnlyWindowName}) async => false,
      );

      final result = await dialer.launchDialer('*3114*4*1234567890123456*10000#');

      expect(result.status, equals(UssdResultStatus.failed));
      expect(result.errorMessage, contains('launchUrl=false'));
    });
  });
}
