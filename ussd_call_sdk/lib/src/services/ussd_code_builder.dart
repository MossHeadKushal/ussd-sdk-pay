import '../config/ussd_format.dart';
import '../models/ussd_payment_request.dart';

/// Service responsible for validating and constructing the exact USSD execution string.
class UssdCodeBuilder {
  const UssdCodeBuilder();

  /// Builds a validated USSD string for the provided [request] and [format].
  ///
  /// Throws [UssdValidationException] if any validation constraint is breached.
  ///
  /// Format A (`withSeparator`):
  /// `*<serviceCode>*<vendorId>*<pan>*<amountPaisa>#`
  /// e.g. `*3114*4*1234567890123456*10000#`
  ///
  /// Format B (`withoutSeparator`):
  /// `*<serviceCode>*<vendorId>*<pan><amountPaisa>#`
  /// e.g. `*3114*4*123456789012345610000#`
  String build({
    required UssdPaymentRequest request,
    required UssdFormat format,
  }) {
    // Validate request constraints first
    request.validate();

    switch (format) {
      case UssdFormat.withSeparator:
        return '*${request.serviceCode}*${request.vendorId}*${request.pan}*${request.amountPaisa}#';
      case UssdFormat.withoutSeparator:
        return '*${request.serviceCode}*${request.vendorId}*${request.pan}${request.amountPaisa}#';
    }
  }

  /// Builds a masked version of the USSD string suitable for logging or UI display.
  ///
  /// Replaces the sensitive 16-digit PAN with its masked representation to prevent
  /// sensitive account numbers from leaking into system logs.
  String buildMasked({
    required UssdPaymentRequest request,
    required UssdFormat format,
  }) {
    switch (format) {
      case UssdFormat.withSeparator:
        return '*${request.serviceCode}*${request.vendorId}*${request.maskedPan}*${request.amountPaisa}#';
      case UssdFormat.withoutSeparator:
        return '*${request.serviceCode}*${request.vendorId}*${request.maskedPan}${request.amountPaisa}#';
    }
  }
}
