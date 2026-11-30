/// Base exception class for all errors originating within the USSD SDK.
abstract class UssdSdkException implements Exception {
  /// Description of the error.
  final String message;

  /// Optional underlying error or cause.
  final Object? cause;

  const UssdSdkException(this.message, [this.cause]);

  @override
  String toString() => message;
}

/// Thrown when validation fails on any of the input parameters.
class UssdValidationException extends UssdSdkException {
  /// The parameter field name that failed validation.
  final String field;

  const UssdValidationException({
    required this.field,
    required String message,
  }) : super(message);

  @override
  String toString() => 'UssdValidationException($field): $message';
}

/// Thrown when the native phone dialer cannot be launched.
class UssdDialerException extends UssdSdkException {
  const UssdDialerException(super.message, [super.cause]);

  @override
  String toString() => 'UssdDialerException: $message';
}
