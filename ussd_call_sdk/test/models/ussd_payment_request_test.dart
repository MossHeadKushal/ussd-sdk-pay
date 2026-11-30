import 'package:flutter_test/flutter_test.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  group('UssdPaymentRequest Validation', () {
    test('1. Valid PAN - validates successfully without error', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      expect(() => request.validate(), returnsNormally);
    });

    test('2. Invalid PAN - rejects length != 16, letters, and special characters', () {
      // Too short
      final shortPan = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '123456789012345',
        amountPaisa: 10000,
      );
      expect(
        () => shortPan.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'pan',
        )),
      );

      // Too long
      final longPan = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '12345678901234567',
        amountPaisa: 10000,
      );
      expect(
        () => longPan.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'pan',
        )),
      );

      // Alphabetic characters
      final alphaPan = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '123456789012345A',
        amountPaisa: 10000,
      );
      expect(
        () => alphaPan.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'pan',
        )),
      );

      // Special characters / symbols
      final symbolPan = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234-5678-901234',
        amountPaisa: 10000,
      );
      expect(
        () => symbolPan.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'pan',
        )),
      );
    });

    test('3. Invalid Vendor ID - rejects empty or non-numeric characters', () {
      // Empty
      final emptyVendor = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '  ',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );
      expect(
        () => emptyVendor.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'vendorId',
        )),
      );

      // Non-numeric
      final nonNumericVendor = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: 'v4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );
      expect(
        () => nonNumericVendor.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'vendorId',
        )),
      );
    });

    test('4. Invalid Service Code - rejects empty or non-numeric characters', () {
      // Empty
      final emptyService = UssdPaymentRequest(
        serviceCode: '',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );
      expect(
        () => emptyService.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'serviceCode',
        )),
      );

      // Non-numeric
      final nonNumericService = UssdPaymentRequest(
        serviceCode: '*3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );
      expect(
        () => nonNumericService.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'serviceCode',
        )),
      );
    });

    test('5. Zero amount - rejects amountPaisa == 0', () {
      final zeroAmount = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 0,
      );
      expect(
        () => zeroAmount.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'amountPaisa',
        )),
      );
    });

    test('6. Negative amount - rejects amountPaisa < 0', () {
      final negativeAmount = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: -500,
      );
      expect(
        () => negativeAmount.validate(),
        throwsA(isA<UssdValidationException>().having(
          (e) => e.field,
          'field',
          'amountPaisa',
        )),
      );
    });

    test('PAN Masking - correctly masks first 12 digits', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      expect(request.maskedPan, equals('************3456'));
    });

    test('toString() - does NOT expose unmasked PAN', () {
      final request = UssdPaymentRequest(
        serviceCode: '3114',
        vendorId: '4',
        pan: '1234567890123456',
        amountPaisa: 10000,
      );

      final str = request.toString();
      expect(str.contains('1234567890123456'), isFalse);
      expect(str.contains('************3456'), isTrue);
    });
  });
}
