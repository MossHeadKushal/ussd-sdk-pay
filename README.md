# USSD Calling Flutter SDK Workspace

This repository houses the reusable Flutter SDK (`ussd_call_sdk`) for generating and initiating USSD payments via the device's native dialer.

## Directory Structure

```
USSD-Sdk-pay/
├── README.md                          # Workspace documentation
└── ussd_call_sdk/                     # Reusable Flutter SDK package
    ├── README.md                      # Comprehensive SDK documentation
    ├── pubspec.yaml                   # Package dependencies
    ├── lib/
    │   ├── ussd_call_sdk.dart         # Main entrypoint & exports
    │   └── src/
    │       ├── config/
    │       │   └── ussd_format.dart   # USSD format enum (Format A & B)
    │       ├── exceptions/
    │       │   └── ussd_sdk_exception.dart # Custom SDK exceptions
    │       ├── models/
    │       │   ├── ussd_payment_request.dart # Validated request model
    │       │   └── ussd_result.dart   # Result statuses
    │       ├── services/
    │       │   ├── ussd_code_builder.dart # USSD string builder
    │       │   └── ussd_dialer.dart   # Native dialer launcher
    │       └── ui/
    │           └── ussd_confirmation_dialog.dart # Masked confirmation UI
    ├── test/                          # Unit and widget test suite
    └── example/                       # Example testing application
        ├── lib/
        │   └── main.dart              # Interactive SDK demo app
        └── test/
            └── widget_test.dart       # Example app test
```

## Getting Started

1. Navigate to the SDK directory:
   ```bash
   cd ussd_call_sdk
   ```

2. Run tests:
   ```bash
   flutter test
   ```

3. Run static analysis:
   ```bash
   flutter analyze
   ```

4. Launch the example app:
   ```bash
   cd example
   flutter run
   ```
