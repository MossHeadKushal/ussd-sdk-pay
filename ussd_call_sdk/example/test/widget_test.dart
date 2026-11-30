import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example/main.dart';

void main() {
  testWidgets('Example app renders input fields and preview', (tester) async {
    await tester.pumpWidget(const UssdSdkExampleApp());
    await tester.pumpAndSettle();

    // Verify key fields exist
    expect(find.text('USSD Payment SDK Test'), findsOneWidget);
    expect(find.text('Payment Parameters'), findsOneWidget);
    expect(find.byKey(const Key('input_service_code')), findsOneWidget);
    expect(find.byKey(const Key('input_vendor_id')), findsOneWidget);
    expect(find.byKey(const Key('input_pan')), findsOneWidget);
    expect(find.byKey(const Key('input_amount')), findsOneWidget);

    // Verify default Format A preview code
    expect(find.text('*3114*4*1234567890123456*10000#'), findsOneWidget);

    // Scroll to Format B radio and select it
    await tester.ensureVisible(find.byKey(const Key('format_b_radio')));
    await tester.tap(find.byKey(const Key('format_b_radio')));
    await tester.pumpAndSettle();

    // Verify Format B preview code
    await tester.ensureVisible(find.text('*3114*4*123456789012345610000#'));
    expect(find.text('*3114*4*123456789012345610000#'), findsOneWidget);

    // Verify initiate button is present
    expect(find.byKey(const Key('example_initiate_button')), findsOneWidget);
  });
}
