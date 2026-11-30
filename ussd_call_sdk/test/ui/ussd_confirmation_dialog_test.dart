import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  group('UssdConfirmationDialog Widget Tests', () {
    final testRequest = UssdPaymentRequest(
      serviceCode: '3114',
      vendorId: '4',
      pan: '1234567890123456',
      amountPaisa: 10000,
    );

    testWidgets('Detailed style: Displays masked PAN, vendor ID, amount, and actions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => UssdConfirmationDialog.show(
                  context: context,
                  request: testRequest,
                  dialogStyle: UssdDialogStyle.detailed,
                ),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      // Open dialog
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Check contents
      expect(find.text('Payment Confirmation'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      expect(find.text('************3456'), findsOneWidget);
      expect(find.text('10000 paisa'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Call'), findsOneWidget);

      // Verify unmasked PAN is never shown on screen
      expect(find.text('1234567890123456'), findsNothing);
    });

    testWidgets('ActionSheet style (Default): Displays Call header, USSD code, and direct buttons', (tester) async {
      SimCardInfo? selectedSim;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => UssdConfirmationDialog.show(
                  context: context,
                  request: testRequest,
                  ussdCode: '*3114*4*1234567890123456*10000#',
                  dialogStyle: UssdDialogStyle.actionSheet,
                  availableSims: const [
                    SimCardInfo(
                      subscriptionId: 1,
                      simSlotIndex: 0,
                      displayName: 'NTC Personal',
                      carrierName: 'NTC',
                    ),
                    SimCardInfo(
                      subscriptionId: 2,
                      simSlotIndex: 1,
                      displayName: 'Ncell Personal',
                      carrierName: 'Ncell',
                    ),
                  ],
                  onSimSelected: (sim) => selectedSim = sim,
                ),
                child: const Text('Open Action Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Action Sheet'));
      await tester.pumpAndSettle();

      // Verify layout matching iOS action sheet format
      expect(find.text('Call'), findsOneWidget);
      expect(find.text('*3114*4*1234567890123456*10000# from'), findsOneWidget);
      expect(find.text('NTC Personal'), findsOneWidget);
      expect(find.text('Ncell Personal'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);

      // Tapping Ncell Personal immediately selects SIM 2 and pops true
      await tester.tap(find.text('Ncell Personal'));
      await tester.pumpAndSettle();

      expect(selectedSim, isNotNull);
      expect(selectedSim!.subscriptionId, equals(2));
      expect(selectedSim!.displayName, equals('Ncell Personal'));
    });

    testWidgets('Pressing Call pops with true', (tester) async {
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  dialogResult = await UssdConfirmationDialog.show(
                    context: context,
                    request: testRequest,
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ussd_dialog_call_button')));
      await tester.pumpAndSettle();

      expect(dialogResult, isTrue);
    });

    testWidgets('Pressing Cancel pops with false', (tester) async {
      bool? dialogResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  dialogResult = await UssdConfirmationDialog.show(
                    context: context,
                    request: testRequest,
                  );
                },
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('ussd_dialog_cancel_button')));
      await tester.pumpAndSettle();

      expect(dialogResult, isFalse);
    });
  });
}
