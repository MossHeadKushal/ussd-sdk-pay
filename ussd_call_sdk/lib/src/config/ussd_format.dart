/// Supported USSD formats for telecom gateways (such as NTC).
enum UssdFormat {
  /// Format A: With separator between PAN and amount.
  /// Example: `*3114*4*1234567890123456*10000#`
  /// Structure: `*<serviceCode>*<vendorId>*<pan>*<amountPaisa>#`
  withSeparator,

  /// Format B: Without separator between PAN and amount.
  /// Example: `*3114*4*123456789012345610000#`
  /// Structure: `*<serviceCode>*<vendorId>*<pan><amountPaisa>#`
  withoutSeparator;

  /// User-friendly label for display in UI.
  String get label {
    switch (this) {
      case UssdFormat.withSeparator:
        return 'Format A (With Separator)';
      case UssdFormat.withoutSeparator:
        return 'Format B (Without Separator)';
    }
  }

  /// Structural description of the format.
  String get templateDescription {
    switch (this) {
      case UssdFormat.withSeparator:
        return '*<serviceCode>*<vendorId>*<pan>*<amountPaisa>#';
      case UssdFormat.withoutSeparator:
        return '*<serviceCode>*<vendorId>*<pan><amountPaisa>#';
    }
  }
}
