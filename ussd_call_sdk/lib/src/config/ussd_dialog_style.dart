/// Visual appearance and layout modes for the USSD confirmation dialog.
enum UssdDialogStyle {
  /// iOS action-sheet style matching the Apple native dialer sheet.
  ///
  /// Displays:
  /// - "Call <ussdCode> from"
  /// - Direct action pill buttons for each active SIM (e.g. NTC Personal, Ncell Personal)
  /// - Neutral Cancel pill button
  ///
  /// Tapping a SIM button executes the USSD immediately on that SIM (in-app on Android,
  /// or launching dialer on iOS).
  actionSheet,

  /// Detailed Material 3 dialog displaying transaction attributes (Vendor, Masked PAN,
  /// Amount in Paisa), SIM radio selector, execution hint, and Cancel/Call buttons.
  detailed,
}
