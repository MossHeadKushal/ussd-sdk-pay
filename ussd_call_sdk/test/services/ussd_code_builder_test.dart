import 'package:flutter_test/flutter_test.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  group('UssdCodeBuilder', () {
    const builder = UssdCodeBuilder();

    test('7. Format A generation - with separator between PAN and amount', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      final code = builder.build(
        request: request,
        format: UssdFormat.withSeparator,
      );

      expect(code, equals('*3114*4*1234567890123456*10000#'));
    });

    test('8. Format B generation - without separator between PAN and amount', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      final code = builder.build(
        request: request,
        format: UssdFormat.withoutSeparator,
      );

      expect(code, equals('*3114*4*123456789012345610000#'));
    });

    test('Configurable service code and vendor ID generation', () {
      final request = UssdPaymentRequest(
        serviceCode: '9988',
        vendorId: '89',
        pan: '9876543210987654',
        amountPaisa: 25000,
      );

      final codeA = builder.build(
        request: request,
        format: UssdFormat.withSeparator,
      );
      expect(codeA, equals('*9988*89*9876543210987654*25000#'));

      final codeB = builder.build(
        request: request,
        format: UssdFormat.withoutSeparator,
      );
      expect(codeB, equals('*9988*89*987654321098765425000#'));
    });

    test('sendAmountInRupees formats amount in Rupees in USSD string while keeping paisa', () {
      final request = UssdPaymentRequest.fromRupees(
        serviceCode: '31124',
        vendorId: '1',
        pan: '1491631061111198',
        amountRupees: 50,
      );

      // Verify internal paisa state
      expect(request.amountPaisa, equals(5000));
      expect(request.dialAmount, equals(50));
      expect(request.amountRupees, equals(50.0));

      final code = builder.build(
        request: request,
        format: UssdFormat.withSeparator,
      );
      expect(code, equals('*31124*1*1491631061111198*50#'));
    });

    test('9. Invalid input handling - throws validation exception before building code', () {
      final invalidRequest = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: 'invalid_pan_number',
        amountPaisa: 10000,
      );

      expect(
        () => builder.build(
          request: invalidRequest,
          format: UssdFormat.withSeparator,
        ),
        throwsA(isA<UssdValidationException>()),
      );
    });

    test('buildMasked - returns sanitized USSD string without revealing full PAN', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      final maskedA = builder.buildMasked(
        request: request,
        format: UssdFormat.withSeparator,
      );
      // Format A has separator '*' before PAN: '*3114*4*' + '************3456' + '*10000#'
      expect(maskedA, equals('*3114*4*${request.maskedPan}*10000#'));
      expect(maskedA.contains('1234567890123456'), isFalse);

      final maskedB = builder.buildMasked(
        request: request,
        format: UssdFormat.withoutSeparator,
      );
      // Format B has separator '*' before PAN: '*3114*4*' + '************3456' + '10000#'
      expect(maskedB, equals('*3114*4*${request.maskedPan}10000#'));
      expect(maskedB.contains('1234567890123456'), isFalse);
    });
  });
}
