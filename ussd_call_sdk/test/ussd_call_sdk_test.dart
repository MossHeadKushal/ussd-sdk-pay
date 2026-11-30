import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  group('UssdCallSdk Public API Integration Tests', () {
    final validRequest = UssdPaymentRequest(
      serviceCode: '3114',
      vendorId: '4',
      pan: '1234567890123456',
      amountPaisa: 10000,
    );

    test('buildUssdCode helper returns exact format strings', () {
      final codeA = UssdCallSdk.buildUssdCode(
        request: validRequest,
        format: UssdFormat.withSeparator,
      );
      expect(codeA, equals('*3114*4*1234567890123456*10000#'));

      final codeB = UssdCallSdk.buildUssdCode(
        request: validRequest,
        format: UssdFormat.withoutSeparator,
      );
      expect(codeB, equals('*3114*4*123456789012345610000#'));
    });

    testWidgets('iOS Device: Confirmation -> Hands off to native dialer (tel:)', (tester) async {
      String? dialedCode;

      final mockDialer = UssdDialer(
        canLaunchUrl: (uri) async => true,
        launchUrl: (uri, {mode = LaunchMode.platformDefault, webViewConfiguration = const WebViewConfiguration(), webOnlyWindowName}) async {
          dialedCode = uri.toString();
          return true;
        },
      );

      final iosInAppService = UssdInAppService(
        targetPlatform: TargetPlatform.iOS,
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    format: UssdFormat.withSeparator,
                    dialogStyle: UssdDialogStyle.detailed,
                    dialer: mockDialer,
                    inAppService: iosInAppService,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Verify iOS hint appears
      expect(find.byKey(const Key('ussd_dialog_execution_hint')), findsOneWidget);
      expect(find.text('Will prompt in Apple dialer'), findsOneWidget);

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.dialerOpened));
      expect(result!.isDialerOpened, isTrue);
      expect(dialedCode, equals('tel:*3114*4*1234567890123456*10000%23'));
    });

    testWidgets('Android Device: Confirmation -> Executes USSD in-app directly', (tester) async {
      String? executedCode;
      int? usedSubId;

      final androidInAppService = UssdInAppService(
        targetPlatform: TargetPlatform.android,
        hasPermission: () async => true,
        getSimCards: () async => const [],
        sendUssd: ({required code, subscriptionId}) async {
          executedCode = code;
          usedSubId = subscriptionId;
          return const UssdInAppExecutionResult(
            success: true,
            response: 'Transaction completed. Balance NPR 500 deducted.',
          );
        },
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    format: UssdFormat.withSeparator,
                    dialogStyle: UssdDialogStyle.detailed,
                    inAppService: androidInAppService,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Verify Android direct execution hint
      expect(find.text('Direct execution in app (Android)'), findsOneWidget);

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.inAppExecuted));
      expect(result!.isInAppExecuted, isTrue);
      expect(result!.ussdResponse, contains('Transaction completed'));
      expect(executedCode, equals('*3114*4*1234567890123456*10000#'));
      expect(usedSubId, isNull);
    });

    testWidgets('Android Device Multi-SIM: allows selecting SIM and uses selected subscriptionId', (tester) async {
      int? usedSubId;

      final androidInAppService = UssdInAppService(
        targetPlatform: TargetPlatform.android,
        hasPermission: () async => true,
        getSimCards: () async => const [
          SimCardInfo(
            subscriptionId: 101,
            simSlotIndex: 0,
            displayName: 'NTC Personal',
            carrierName: 'Nepal Telecom',
          ),
          SimCardInfo(
            subscriptionId: 202,
            simSlotIndex: 1,
            displayName: 'Ncell Work',
            carrierName: 'Ncell',
          ),
        ],
        sendUssd: ({required code, subscriptionId}) async {
          usedSubId = subscriptionId;
          return const UssdInAppExecutionResult(
            success: true,
            response: 'Paid via chosen SIM',
          );
        },
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    dialogStyle: UssdDialogStyle.detailed,
                    inAppService: androidInAppService,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Both SIMs appear
      expect(find.textContaining('NTC Personal'), findsOneWidget);
      expect(find.textContaining('Ncell Work'), findsOneWidget);

      // Tap on SIM 2 (Ncell)
      await tester.tap(find.byKey(const Key('ussd_dialog_sim_1')));
      await tester.pumpAndSettle();

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.isInAppExecuted, isTrue);
      expect(usedSubId, equals(202));
    });

    testWidgets('Android Fallback to Direct Call: If session USSD fails, makes direct call', (tester) async {
      String? directCalledCode;

      final androidInAppService = UssdInAppService(
        targetPlatform: TargetPlatform.android,
        hasPermission: () async => true,
        getSimCards: () async => const [],
        sendUssd: ({required code, subscriptionId}) async {
          return const UssdInAppExecutionResult(
            success: false,
            reason: 'USSD_EXECUTION_FAILED',
            message: 'Carrier MMI code error',
          );
        },
        makeDirectCall: ({required code, subscriptionId}) async {
          directCalledCode = code;
          return const UssdInAppExecutionResult(
            success: true,
            message: 'Direct call placed',
          );
        },
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    dialogStyle: UssdDialogStyle.detailed,
                    inAppService: androidInAppService,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.directCallInitiated));
      expect(result!.isDirectCallInitiated, isTrue);
      expect(directCalledCode, equals('*3114*4*1234567890123456*10000#'));
    });

    testWidgets('Android Fallback: If both in-app USSD and direct call fail, falls back to dialer', (tester) async {
      String? dialedCode;

      final mockDialer = UssdDialer(
        canLaunchUrl: (uri) async => true,
        launchUrl: (uri, {mode = LaunchMode.platformDefault, webViewConfiguration = const WebViewConfiguration(), webOnlyWindowName}) async {
          dialedCode = uri.toString();
          return true;
        },
      );

      final androidInAppService = UssdInAppService(
        targetPlatform: TargetPlatform.android,
        hasPermission: () async => true,
        getSimCards: () async => const [],
        sendUssd: ({required code, subscriptionId}) async {
          return const UssdInAppExecutionResult(
            success: false,
            reason: 'USSD_EXECUTION_FAILED',
            message: 'Carrier MMI code error',
          );
        },
        makeDirectCall: ({required code, subscriptionId}) async {
          return const UssdInAppExecutionResult(
            success: false,
            reason: 'DIRECT_CALL_FAILED',
            message: 'Direct call failed',
          );
        },
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    fallbackToDialer: true,
                    dialer: mockDialer,
                    inAppService: androidInAppService,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.dialerOpened));
      expect(result!.isFallbackToDialer, isTrue);
      expect(dialedCode, equals('tel:*3114*4*1234567890123456*10000%23'));
    });

    testWidgets('Confirmation cancellation - User cancels -> cancelled', (tester) async {
      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    executionMode: UssdExecutionMode.dialerOnly,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Press Cancel
      await tester.tap(find.byKey(const Key('ussd_dialog_cancel_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.cancelled));
      expect(result!.isCancelled, isTrue);
    });

    testWidgets('Validation error does not show dialog and returns failed result', (tester) async {
      final invalidRequest = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: 'short_pan',
        amountPaisa: 10000,
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: invalidRequest,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Dialog should never be shown
      expect(find.byKey(const Key('ussd_dialog_title')), findsNothing);
      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.failed));
      expect(result!.isFailed, isTrue);
      expect(result!.errorMessage, contains('pan'));
    });

    testWidgets('Dialer failure returns failed result', (tester) async {
      final mockDialer = UssdDialer(
        canLaunchUrl: (uri) async => false,
      );

      UssdResult? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await UssdCallSdk.showCallConfirmation(
                    context: context,
                    request: validRequest,
                    executionMode: UssdExecutionMode.dialerOnly,
                    dialer: mockDialer,
                  );
                },
                child: const Text('Pay'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pay'));
      await tester.pumpAndSettle();

      // Press Call
      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(result, isNotNull);
      expect(result!.status, equals(UssdResultStatus.failed));
      expect(result!.isFailed, isTrue);
    });
  });
}
