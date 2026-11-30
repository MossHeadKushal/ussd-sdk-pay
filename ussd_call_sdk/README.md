# USSD Calling Flutter SDK (`ussd_call_sdk`)

A modular, production-ready Flutter SDK designed to initiate telco USSD payment requests (e.g., Fonepay / NTC) by constructing validated USSD strings, displaying an intuitive confirmation dialog, and executing USSD using device-aware routing:
- **Android**: Automatically executes USSD **directly inside the app** via `TelephonyManager.sendUssdRequest` (Android 8.0+) and captures carrier responses, with multi-SIM support and automatic fallback to dialer.
- **Apple iOS**: Seamlessly routes to the **system phone dialer** (`tel:` URI) to strictly comply with iOS telephony and sandbox security restrictions.

---

## 1. Platform-Aware USSD Execution

| Platform | Routing Behavior | Underlying Mechanism | User Experience |
| :--- | :--- | :--- | :--- |
| **Android** | **Direct In-App Execution** | `TelephonyManager.sendUssdRequest` (API 26+) | Executes silently inside the app without opening phone dialer. Receives carrier response string back in app. |
| **Apple (iOS)** | **Native Dialer Sheet** | System `tel:` URL scheme | Opens iOS prompt showing the USSD string with SIM selection buttons (e.g. NTC Personal / Ncell Personal) and Call button. |
| **Android Fallback** | **Native Dialer Fallback** | Standard OS intent (`tel:`) | If user denies `CALL_PHONE` or device carrier rejects direct MMI, automatically opens dialer so user is never blocked. |

```mermaid
flowchart TD
    A[User Confirms Payment] --> B{Detect Device Platform}
    B -->|Android| C{Check CALL_PHONE Permission}
    C -->|Granted| D[TelephonyManager.sendUssdRequest]
    D -->|Success| E[Return inAppExecuted with Carrier Response]
    D -->|Failure / Denied| F[Fallback to Native Phone Dialer]
    B -->|Apple iOS| G[Launch Native Phone Dialer tel:]
    G --> H[Return dialerOpened]
```

---

## 2. Features

- **Smart Device Auto-Detection**:
  - Automatically identifies Android vs. iOS and routes execution appropriately.
  - Configurable via `UssdExecutionMode` (`auto`, `inAppOnly`, `dialerOnly`).
- **Android Multi-SIM Support**:
  - Detects active SIM cards (e.g. SIM 1: NTC, SIM 2: Ncell).
  - Displays SIM selector inside the confirmation dialog, or allows programmatically selecting `subscriptionId`.
- **Direct Carrier Response Capture (Android)**:
  - Captures the exact carrier response text (`ussdResponse`) when executed in-app.
- **Dual USSD Format Support**:
  - Format A (with separator): `*<serviceCode>*<vendorId>*<pan>*<amountPaisa>#`
  - Format B (without separator): `*<serviceCode>*<vendorId>*<pan><amountPaisa>#`
- **Strict Input Validation**: Validates 16-digit PAN, numeric vendor ID, configurable service code, and positive integer amounts before execution.
- **Built-in Security & PCI-DSS Hygiene**:
  - Sensitive 16-digit PAN is partially masked (`************3456`) in all dialogs and logs.
  - SDK logs and `toString()` outputs never expose unmasked PAN numbers or full USSD strings.
- **Confirmation UI Dialog**: Clean Material 3 confirmation dialog presenting vendor, masked PAN, amount, SIM selection, and execution hints.
- **Dialer URI Encoding**: Proper URI percent-encoding of `#` (`%23`) ensuring the iOS or Android dialer intent never strips the terminating hash symbol.
- **100% Automated Test Coverage**: Unit and widget test suite covering validation, platform branching, SIM routing, fallbacks, and UI dialogs.

---

## 3. Supported USSD Formats

The SDK supports two formats configurable via `UssdFormat`:

| Format Enum | Description | Pattern | Example |
| :--- | :--- | :--- | :--- |
| `UssdFormat.withSeparator` (Format A) | Separator `*` between PAN and Amount | `*<serviceCode>*<vendorId>*<pan>*<amountPaisa>#` | `*3114*4*1234567890123456*10000#` |
| `UssdFormat.withoutSeparator` (Format B) | Direct concatenation of PAN and Amount | `*<serviceCode>*<vendorId>*<pan><amountPaisa>#` | `*3114*4*123456789012345610000#` |

---

## 4. Setup & Permissions

### Android Configuration

1. In your application's `android/app/src/main/AndroidManifest.xml`, declare permissions:
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Required for direct in-app USSD execution on Android -->
    <uses-permission android:name="android.permission.CALL_PHONE" />
    <uses-permission android:name="android.permission.READ_PHONE_STATE" />

    <!-- Queries declaration for phone dialer intent visibility -->
    <queries>
        <intent>
            <action android:name="android.intent.action.DIAL" />
            <data android:scheme="tel" />
        </intent>
    </queries>
</manifest>
```

> **Note**: The SDK automatically handles requesting `CALL_PHONE` runtime permission. If the user denies permission, the SDK automatically falls back to opening the native dialer without failing the transaction.

### iOS Configuration

No extra permissions required. iOS strictly handles telephony via the system `tel:` URL scheme.

---

## 5. API Usage Guide

### Basic Integration (Auto Platform Detection)

```dart
import 'package:flutter/material.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

Future<void> initiatePayment(BuildContext context) async {
  final request = UssdPaymentRequest(
    serviceCode: '3114',
    vendorId: '4',
    pan: '1234567890123456',
    amountPaisa: 10000, // NPR 100.00
  );

  final result = await UssdCallSdk.showCallConfirmation(
    context: context,
    request: request,
    format: UssdFormat.withSeparator,
    executionMode: UssdExecutionMode.auto, // Auto: Android in-app, iOS dialer
    fallbackToDialer: true,              // Fall back to dialer if in-app USSD fails
  );

  switch (result.status) {
    case UssdResultStatus.inAppExecuted:
      print('Direct in-app execution succeeded!');
      print('Carrier response: ${result.ussdResponse}');
      break;

    case UssdResultStatus.dialerOpened:
      if (result.isFallbackToDialer) {
        print('Fell back to phone dialer because in-app USSD was unavailable.');
      } else {
        print('Apple/Native dialer opened. User must complete call in dialer.');
      }
      break;

    case UssdResultStatus.cancelled:
      print('User cancelled confirmation.');
      break;

    case UssdResultStatus.failed:
      print('Failed: ${result.message} (${result.errorMessage})');
      break;
  }
}
```

---

### Direct Execution Without Dialog

For custom checkout interfaces:

```dart
final ussdCode = UssdCallSdk.buildUssdCode(
  request: request,
  format: UssdFormat.withSeparator,
);

final result = await UssdCallSdk.executeUssd(
  ussdCode: ussdCode,
  executionMode: UssdExecutionMode.auto,
  fallbackToDialer: true,
);
```

---

## 6. Execution Modes

| Mode | Behavior on Android | Behavior on Apple iOS |
| :--- | :--- | :--- |
| `UssdExecutionMode.auto` *(Default)* | Attempts in-app USSD (`sendUssdRequest`). Falls back to dialer on permission denial or failure. | Opens native phone dialer (`tel:`). |
| `UssdExecutionMode.inAppOnly` | Executes in-app via `TelephonyManager`. Fails if not supported or denied. | Fails (`PLATFORM_NOT_SUPPORTED`). |
| `UssdExecutionMode.dialerOnly` | Always opens phone dialer. | Always opens phone dialer. |

---

## 7. Running Tests

```bash
cd ussd_call_sdk
flutter test
```
