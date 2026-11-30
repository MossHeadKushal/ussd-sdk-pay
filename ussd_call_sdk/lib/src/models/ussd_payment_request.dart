import '../exceptions/ussd_sdk_exception.dart';

/// Represents a USSD payment request passed by a host application.
///
/// Holds the necessary transaction information to construct and trigger
/// a USSD payment string. Strictly adheres to telco payment parameters:
/// [serviceCode], [vendorId], [pan], and [amountPaisa].
/// Application-specific fields such as remarks are deliberately rejected.
class UssdPaymentRequest {
  /// Telco service code (e.g., '3114'). Must contain only numeric digits and cannot be empty.
  final String serviceCode;

  /// Merchant or vendor identification code (e.g., '4'). Must contain only numeric digits and cannot be empty.
  final String vendorId;

  /// Primary Account Number or Merchant Identification Code.
  /// Standard card PANs contain 16 numeric digits; merchant codes/wallet accounts contain 6-19 digits.
  final String pan;

  /// Transaction amount denominated in paisa (e.g., 10000 paisa = 100 NPR).
  /// Must be an integer strictly greater than zero.
  final int amountPaisa;

  /// When true, formats the amount in the USSD string as Rupees (e.g., 50 NPR)
  /// instead of Paisa (e.g., 5000 paisa).
  /// Defaults to false for backward compatibility.
  final bool sendAmountInRupees;

  /// When true, allows PAN / merchant identifier lengths between 6 and 19 digits.
  /// When false (default), strictly enforces exactly 16 numeric digits.
  final bool allowFlexiblePanLength;

  /// Amount to be placed into the USSD call string.
  /// If [sendAmountInRupees] is true, returns amount in Rs (`amountPaisa ~/ 100`).
  /// Otherwise, returns [amountPaisa].
  int get dialAmount => sendAmountInRupees ? (amountPaisa ~/ 100) : amountPaisa;

  /// Amount expressed in Rupees as a double.
  double get amountRupees => amountPaisa / 100.0;

  /// Creates a [UssdPaymentRequest].
  ///
  /// Set [validateOnCreation] to true to validate parameters immediately upon instantiation.
  UssdPaymentRequest({
    required this.serviceCode,
    required this.vendorId,
    required this.pan,
    required this.amountPaisa,
    this.sendAmountInRupees = false,
    this.allowFlexiblePanLength = false,
    bool validateOnCreation = false,
  }) {
    if (validateOnCreation) {
      validate();
    }
  }

  /// Creates a [UssdPaymentRequest] by specifying the amount directly in Rupees (Rs).
  ///
  /// The SDK automatically maintains [amountPaisa] in the background (Rs * 100).
  /// When [sendAmountInRupees] is true (default), the dialed USSD string will contain
  /// the Rupee amount (e.g. 50 instead of 5000).
  factory UssdPaymentRequest.fromRupees({
    required String serviceCode,
    required String vendorId,
    required String pan,
    required num amountRupees,
    bool sendAmountInRupees = true,
    bool allowFlexiblePanLength = false,
    bool validateOnCreation = false,
  }) {
    final paisa = (amountRupees * 100).round();
    return UssdPaymentRequest(
      serviceCode: serviceCode,
      vendorId: vendorId,
      pan: pan,
      amountPaisa: paisa,
      sendAmountInRupees: sendAmountInRupees,
      allowFlexiblePanLength: allowFlexiblePanLength,
      validateOnCreation: validateOnCreation,
    );
  }

  static final RegExp _numericOnlyRegex = RegExp(r'^[0-9]+$');
  static final RegExp _panRegex = RegExp(r'^[0-9]{16}$');
  static final RegExp _flexiblePanRegex = RegExp(r'^[0-9]{6,19}$');

  /// Validates all parameters according to SDK specifications.
  ///
  /// Throws [UssdValidationException] if any validation rule is violated.
  void validate() {
    // 1. Service Code Validation
    if (serviceCode.trim().isEmpty) {
      throw const UssdValidationException(
        field: 'serviceCode',
        message: 'Service code must not be empty.',
      );
    }
    if (!_numericOnlyRegex.hasMatch(serviceCode)) {
      throw const UssdValidationException(
        field: 'serviceCode',
        message: 'Service code must contain numeric digits only.',
      );
    }

    // 2. Vendor ID Validation
    if (vendorId.trim().isEmpty) {
      throw const UssdValidationException(
        field: 'vendorId',
        message: 'Vendor ID must not be empty.',
      );
    }
    if (!_numericOnlyRegex.hasMatch(vendorId)) {
      throw const UssdValidationException(
        field: 'vendorId',
        message: 'Vendor ID must contain numeric digits only.',
      );
    }

    // 3. PAN / Merchant ID Validation
    if (allowFlexiblePanLength) {
      if (pan.length < 6 || pan.length > 19) {
        throw UssdValidationException(
          field: 'pan',
          message: 'Payment identifier must be between 6 and 19 digits long. Found ${pan.length} characters.',
        );
      }
      if (!_flexiblePanRegex.hasMatch(pan)) {
        throw const UssdValidationException(
          field: 'pan',
          message: 'Payment identifier must contain numeric digits only without letters, spaces, or symbols.',
        );
      }
    } else {
      if (pan.length != 16) {
        throw UssdValidationException(
          field: 'pan',
          message: 'PAN must be exactly 16 digits long. Found ${pan.length} characters.',
        );
      }
      if (!_panRegex.hasMatch(pan)) {
        throw const UssdValidationException(
          field: 'pan',
          message: 'PAN must contain numeric digits only without letters, spaces, or symbols.',
        );
      }
    }

    // 4. Amount Validation (integer > 0)
    if (amountPaisa <= 0) {
      throw UssdValidationException(
        field: 'amountPaisa',
        message: 'Amount must be greater than zero. Received: $amountPaisa.',
      );
    }
  }

  /// Returns the partially masked PAN for secure display in UI (e.g. `************3456`).
  ///
  /// Never reveals the complete PAN. If the PAN has at least 4 digits, masks all except
  /// the last 4. If fewer than 4 digits, masks all characters.
  String get maskedPan {
    if (pan.length < 4) {
      return '*' * pan.length;
    }
    final last4 = pan.substring(pan.length - 4);
    final maskedPrefix = '*' * (pan.length - 4);
    return '$maskedPrefix$last4';
  }

  @override
  String toString() {
    // Note: Never log or print the unmasked PAN for security & compliance.
    return 'UssdPaymentRequest(serviceCode: $serviceCode, vendorId: $vendorId, pan: $maskedPan, amountPaisa: $amountPaisa)';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UssdPaymentRequest &&
          runtimeType == other.runtimeType &&
          serviceCode == other.serviceCode &&
          vendorId == other.vendorId &&
          pan == other.pan &&
          amountPaisa == other.amountPaisa;

  @override
  int get hashCode =>
      serviceCode.hashCode ^
      vendorId.hashCode ^
      pan.hashCode ^
      amountPaisa.hashCode;
}
