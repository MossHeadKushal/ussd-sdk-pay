/// Status outcomes for USSD SDK operations.
enum UssdResultStatus {
  /// The native phone dialer was successfully opened and populated with the USSD code.
  ///
  /// IMPORTANT: This indicates ONLY that the OS dialer was launched (e.g. on iOS
  /// or when falling back on Android).
  dialerOpened,

  /// The USSD code was executed directly inside the app session (Android API 26+).
  ///
  /// Contains the raw [ussdResponse] string returned by the cellular network.
  inAppExecuted,

  /// A direct cellular call was placed immediately on Android via `Intent.ACTION_CALL`
  /// without opening the phone dialer keypad.
  directCallInitiated,

  /// The user dismissed or cancelled the confirmation dialog before execution.
  cancelled,

  /// An error occurred during request validation, permission check, or execution.
  failed,
}

/// The result returned by SDK operations such as confirmation and execution.
class UssdResult {
  /// The overall status of the operation.
  final UssdResultStatus status;

  /// A descriptive message explaining the outcome.
  final String message;

  /// The raw response string returned by the network if executed directly in-app on Android.
  final String? ussdResponse;

  /// True if the SDK attempted in-app execution but fell back to opening the native dialer.
  final bool isFallbackToDialer;

  /// Detailed error message if [status] is [UssdResultStatus.failed].
  final String? errorMessage;

  /// The underlying exception or error object if [status] is [UssdResultStatus.failed].
  final Object? error;

  const UssdResult({
    required this.status,
    required this.message,
    this.ussdResponse,
    this.isFallbackToDialer = false,
    this.errorMessage,
    this.error,
  });

  /// Factory constructor for a successful dialer launch handoff (iOS or Android fallback).
  factory UssdResult.dialerOpened({
    String message = 'Phone dialer opened. Complete the USSD call in the native dialer.',
    bool isFallbackToDialer = false,
  }) {
    return UssdResult(
      status: UssdResultStatus.dialerOpened,
      message: message,
      isFallbackToDialer: isFallbackToDialer,
    );
  }

  /// Factory constructor for direct in-app USSD execution (Android).
  factory UssdResult.inAppExecuted({
    required String response,
    String message = 'USSD code was executed directly in-app.',
  }) {
    return UssdResult(
      status: UssdResultStatus.inAppExecuted,
      message: message,
      ussdResponse: response,
    );
  }

  /// Factory constructor when a direct phone call is placed on Android without dialer keypad.
  factory UssdResult.directCallInitiated({
    String message = 'USSD call was placed directly from the app.',
  }) {
    return UssdResult(
      status: UssdResultStatus.directCallInitiated,
      message: message,
    );
  }

  /// Factory constructor when the confirmation dialog is cancelled by the user.
  factory UssdResult.cancelled({
    String message = 'Payment request was cancelled by the user.',
  }) {
    return UssdResult(
      status: UssdResultStatus.cancelled,
      message: message,
    );
  }

  /// Factory constructor when an error or validation failure occurs.
  factory UssdResult.failed({
    required String message,
    String? errorMessage,
    Object? error,
  }) {
    return UssdResult(
      status: UssdResultStatus.failed,
      message: message,
      errorMessage: errorMessage ?? message,
      error: error,
    );
  }

  /// Convenience getter to check if the dialer was opened.
  bool get isDialerOpened => status == UssdResultStatus.dialerOpened;

  /// Convenience getter to check if executed directly in-app via session.
  bool get isInAppExecuted => status == UssdResultStatus.inAppExecuted;

  /// Convenience getter to check if a direct call was placed without dialer.
  bool get isDirectCallInitiated => status == UssdResultStatus.directCallInitiated;

  /// Convenience getter to check if the operation was cancelled.
  bool get isCancelled => status == UssdResultStatus.cancelled;

  /// Convenience getter to check if the operation failed.
  bool get isFailed => status == UssdResultStatus.failed;

  @override
  String toString() {
    return 'UssdResult(status: $status, message: $message, isFallback: $isFallbackToDialer, hasResponse: ${ussdResponse != null}, errorMessage: $errorMessage)';
  }
}
