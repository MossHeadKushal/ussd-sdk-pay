import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ussd_call_sdk/ussd_call_sdk.dart';

void main() {
  runApp(const UssdSdkExampleApp());
}

class UssdSdkExampleApp extends StatelessWidget {
  const UssdSdkExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'USSD Calling SDK Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E88E5),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
      home: const UssdSdkHomeScreen(),
    );
  }
}

class UssdSdkHomeScreen extends StatefulWidget {
  const UssdSdkHomeScreen({super.key});

  @override
  State<UssdSdkHomeScreen> createState() => _UssdSdkHomeScreenState();
}

class _UssdSdkHomeScreenState extends State<UssdSdkHomeScreen> {
  final _formKey = GlobalKey<FormState>();

  final _serviceCodeController = TextEditingController(text: '31124');
  final _vendorIdController = TextEditingController(text: '4');
  final _panController = TextEditingController(text: '1234567890123456');
  final _amountController = TextEditingController(text: '10000');

  UssdFormat _selectedFormat = UssdFormat.withSeparator;
  UssdExecutionMode _selectedExecutionMode = UssdExecutionMode.auto;
  UssdResult? _lastResult;
  String? _previewCode;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    _updateCodePreview();
  }

  @override
  void dispose() {
    _serviceCodeController.dispose();
    _vendorIdController.dispose();
    _panController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _updateCodePreview() {
    setState(() {
      try {
        final amount = int.tryParse(_amountController.text.trim()) ?? 0;
        final request = UssdPaymentRequest(
          serviceCode: _serviceCodeController.text.trim(),
          vendorId: _vendorIdController.text.trim(),
          pan: _panController.text.trim(),
          amountPaisa: amount,
        );
        _previewCode = UssdCallSdk.buildUssdCode(
          request: request,
          format: _selectedFormat,
        );
        _validationError = null;
      } catch (e) {
        _previewCode = null;
        _validationError = e.toString();
      }
    });
  }

  Future<void> _handleInitiatePayment() async {
    _lastResult = null;
    _updateCodePreview();

    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Amount must be a valid integer in paisa.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final request = UssdPaymentRequest(
      serviceCode: _serviceCodeController.text.trim(),
      vendorId: _vendorIdController.text.trim(),
      pan: _panController.text.trim(),
      amountPaisa: amount,
    );

    // Call the SDK Public API with auto-detection or chosen mode
    final result = await UssdCallSdk.showCallConfirmation(
      context: context,
      request: request,
      format: _selectedFormat,
      executionMode: _selectedExecutionMode,
    );

    if (!mounted) return;

    setState(() {
      _lastResult = result;
    });

    _showResultSnackbar(result);
  }

  void _showResultSnackbar(UssdResult result) {
    Color bg;
    IconData icon;

    switch (result.status) {
      case UssdResultStatus.inAppExecuted:
        bg = Colors.green[800]!;
        icon = Icons.flash_on;
        break;
      case UssdResultStatus.directCallInitiated:
        bg = Colors.teal[800]!;
        icon = Icons.phone_in_talk;
        break;
      case UssdResultStatus.dialerOpened:
        bg = result.isFallbackToDialer ? Colors.teal[700]! : Colors.blue[700]!;
        icon = Icons.phone_forwarded;
        break;
      case UssdResultStatus.cancelled:
        bg = Colors.orange[800]!;
        icon = Icons.cancel_outlined;
        break;
      case UssdResultStatus.failed:
        bg = Colors.red[700]!;
        icon = Icons.error_outline;
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: bg,
        content: Row(
          children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                result.message,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('USSD Payment SDK Test'),
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildInstructionCard(),
              const SizedBox(height: 16),
              _buildInputCard(),
              const SizedBox(height: 16),
              _buildExecutionModeCard(),
              const SizedBox(height: 16),
              _buildFormatSelectorCard(),
              const SizedBox(height: 16),
              _buildPreviewCard(),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                key: const Key('example_initiate_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _handleInitiatePayment,
                icon: const Icon(Icons.dialer_sip),
                label: const Text(
                  'Launch USSD Confirmation & Dialer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
              if (_lastResult != null) _buildResultCard(_lastResult!),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Card(
      elevation: 0,
      color: Colors.blue.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.blue.shade200),
      ),
      child: const Padding(
        padding: EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SDK Platform Routing Notice',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF0D47A1),
              ),
            ),
            SizedBox(height: 6),
            Text(
              '• Android: Automatically runs USSD in-app (TelephonyManager.sendUssdRequest) and captures the response.\n'
              '• iOS (Apple): Hands off to the system dialer (tel:) to comply with Apple sandbox restrictions.\n'
              '• Multi-SIM Android: Displays SIM selector (SIM 1 / SIM 2) before dialing.\n'
              '• Automatic fallback to dialer if Android permissions are denied.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildExecutionModeCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Platform Execution Mode',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            const Text(
              'Choose how the SDK routes USSD on this device:',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 8),
            RadioListTile<UssdExecutionMode>(
              key: const Key('mode_auto_radio'),
              title: const Text('Auto-Detect (Recommended)'),
              subtitle: const Text('Android: Direct In-App | iOS: Native Dialer'),
              value: UssdExecutionMode.auto,
              groupValue: _selectedExecutionMode,
              onChanged: (val) {
                if (val != null) setState(() => _selectedExecutionMode = val);
              },
            ),
            RadioListTile<UssdExecutionMode>(
              key: const Key('mode_in_app_radio'),
              title: const Text('In-App Only (Android 8.0+)'),
              subtitle: const Text('Executes silently via TelephonyManager'),
              value: UssdExecutionMode.inAppOnly,
              groupValue: _selectedExecutionMode,
              onChanged: (val) {
                if (val != null) setState(() => _selectedExecutionMode = val);
              },
            ),
            RadioListTile<UssdExecutionMode>(
              key: const Key('mode_dialer_radio'),
              title: const Text('Dialer Only (Both Platforms)'),
              subtitle: const Text('Always opens phone dialer via tel: scheme'),
              value: UssdExecutionMode.dialerOnly,
              groupValue: _selectedExecutionMode,
              onChanged: (val) {
                if (val != null) setState(() => _selectedExecutionMode = val);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Payment Parameters',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            TextFormField(
              key: const Key('input_service_code'),
              controller: _serviceCodeController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Service Code',
                helperText: 'Telco USSD service code (e.g. 31124)',
                prefixIcon: Icon(Icons.pin),
              ),
              onChanged: (_) => _updateCodePreview(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('input_vendor_id'),
              controller: _vendorIdController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Vendor ID',
                helperText: 'Assigned merchant/vendor ID (e.g. 4)',
                prefixIcon: Icon(Icons.storefront),
              ),
              onChanged: (_) => _updateCodePreview(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('input_pan'),
              controller: _panController,
              keyboardType: TextInputType.number,
              maxLength: 16,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Primary Account Number (PAN)',
                helperText: 'Exactly 16 numeric digits',
                prefixIcon: Icon(Icons.credit_card),
                counterText: '',
              ),
              onChanged: (_) => _updateCodePreview(),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('input_amount'),
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Amount (in paisa)',
                helperText: 'Integer > 0 (10000 paisa = 100 NPR)',
                prefixIcon: Icon(Icons.monetization_on_outlined),
              ),
              onChanged: (_) => _updateCodePreview(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormatSelectorCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'USSD Format Selection',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            RadioListTile<UssdFormat>(
              key: const Key('format_a_radio'),
              title: const Text('Format A (With Separator)'),
              subtitle: const Text('*<service>*<vendor>*<pan>*<amount>#'),
              value: UssdFormat.withSeparator,
              groupValue: _selectedFormat,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedFormat = val);
                  _updateCodePreview();
                }
              },
            ),
            RadioListTile<UssdFormat>(
              key: const Key('format_b_radio'),
              title: const Text('Format B (Without Separator)'),
              subtitle: const Text('*<service>*<vendor>*<pan><amount>#'),
              value: UssdFormat.withoutSeparator,
              groupValue: _selectedFormat,
              onChanged: (val) {
                if (val != null) {
                  setState(() => _selectedFormat = val);
                  _updateCodePreview();
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    final hasValidCode = _previewCode != null;

    return Card(
      elevation: 1,
      color: hasValidCode ? Colors.grey.shade100 : Colors.red.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: hasValidCode ? Colors.grey.shade300 : Colors.red.shade200,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasValidCode ? 'Generated USSD Preview:' : 'Validation Status:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: hasValidCode ? Colors.black87 : Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 6),
            if (hasValidCode)
              SelectableText(
                _previewCode!,
                style: const TextStyle(
                  fontSize: 16,
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1565C0),
                ),
              )
            else
              Text(
                _validationError ?? 'Invalid input parameters.',
                style: TextStyle(
                  color: Colors.red.shade900,
                  fontSize: 13,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(UssdResult result) {
    Color color;
    String statusTitle;

    switch (result.status) {
      case UssdResultStatus.inAppExecuted:
        color = Colors.teal;
        statusTitle = 'Executed In-App (Android Direct)';
        break;
      case UssdResultStatus.directCallInitiated:
        color = Colors.teal;
        statusTitle = 'Direct Call Initiated (Android)';
        break;
      case UssdResultStatus.dialerOpened:
        color = result.isFallbackToDialer ? Colors.indigo : Colors.green;
        statusTitle = result.isFallbackToDialer
            ? 'Dialer Opened (Fallback)'
            : 'Dialer Opened (Handoff Success)';
        break;
      case UssdResultStatus.cancelled:
        color = Colors.orange;
        statusTitle = 'Cancelled by User';
        break;
      case UssdResultStatus.failed:
        color = Colors.red;
        statusTitle = 'Operation Failed';
        break;
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  result.isInAppExecuted
                      ? Icons.check_circle_outline
                      : result.isDialerOpened
                          ? Icons.phone_forwarded
                          : result.isCancelled
                              ? Icons.info_outline
                              : Icons.error_outline,
                  color: color,
                ),
                const SizedBox(width: 8),
                Text(
                  statusTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(result.message),
            if (result.isInAppExecuted && result.ussdResponse != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.teal.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Carrier USSD Network Response:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.teal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    SelectableText(
                      result.ussdResponse!,
                      style: const TextStyle(
                        fontSize: 14,
                        fontFamily: 'monospace',
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (result.errorMessage != null &&
                result.errorMessage != result.message) ...[
              const SizedBox(height: 6),
              Text(
                'Details: ${result.errorMessage}',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.red.shade700,
                  fontFamily: 'monospace',
                ),
              ),
            ],
            if (result.isDialerOpened) ...[
              const Divider(height: 20),
              Text(
                result.isFallbackToDialer
                    ? 'Note: Direct in-app USSD was unavailable or denied. The SDK seamlessly opened the native dialer as fallback.'
                    : 'Note: The SDK has opened the OS dialer. Complete the transaction by pressing Call.',
                style: TextStyle(
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade700,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
