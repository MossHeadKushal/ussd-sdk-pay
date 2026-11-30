/// Determines how USSD requests are executed across mobile platforms.
enum UssdExecutionMode {
  /// Automatically detects the mobile platform:
  /// - **Android**: Executes the USSD code directly in-app using `TelephonyManager.sendUssdRequest`.
  ///   Falls back to launching the native dialer if permissions are not granted or direct USSD fails.
  /// - **iOS (Apple)**: Hands off to the system dialer via `tel:` URL scheme (prompting the user with the system call sheet).
  auto,

  /// Direct in-app USSD execution (Android only).
  ///
  /// Fails if invoked on non-Android platforms or if `sendUssdRequest` is unsupported.
  inAppOnly,

  /// Always opens the native phone dialer via `tel:` scheme on all platforms (Android & iOS).
  dialerOnly,
}
