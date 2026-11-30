import 'package:flutter/material.dart';

import '../models/sim_card_info.dart';
import '../models/ussd_payment_request.dart';

/// Modal dialog displayed to the user before executing the USSD payment.
///
/// Prompts the user to review the transaction details:
/// - Vendor ID
/// - Partially masked PAN (never the full PAN)
/// - Payment amount in paisa
/// - Optional SIM card selector for multi-SIM Android devices
/// - Clear execution hint (Direct In-App vs. System Dialer)
///
/// Provides [Cancel] and [Call] actions.
class UssdConfirmationDialog extends StatefulWidget {
  /// The validated payment request data.
  final UssdPaymentRequest request;

  /// Optional custom title for the dialog.
  final String title;

  /// Available SIM cards for selection (typically on multi-SIM Android devices).
  final List<SimCardInfo> availableSims;

  /// The initially selected SIM card.
  final SimCardInfo? initialSelectedSim;

  /// Optional hint text indicating how the USSD will be invoked
  /// (e.g. "Will execute directly in-app" or "Will open phone dialer").
  final String? executionHint;

  /// Callback when a SIM card is selected.
  final ValueChanged<SimCardInfo?>? onSimSelected;

  const UssdConfirmationDialog({
    super.key,
    required this.request,
    this.title = 'Payment Confirmation',
    this.availableSims = const [],
    this.initialSelectedSim,
    this.executionHint,
    this.onSimSelected,
  });

  /// Displays the confirmation dialog modally over the current [context].
  ///
  /// Returns `true` if the user pressed [Call], `false` if [Cancel] was pressed,
  /// or `null` if the dialog was dismissed by tapping outside or pressing the back button.
  static Future<bool?> show({
    required BuildContext context,
    required UssdPaymentRequest request,
    String title = 'Payment Confirmation',
    List<SimCardInfo> availableSims = const [],
    SimCardInfo? initialSelectedSim,
    String? executionHint,
    ValueChanged<SimCardInfo?>? onSimSelected,
    bool barrierDismissible = true,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: barrierDismissible,
      builder: (context) => UssdConfirmationDialog(
        request: request,
        title: title,
        availableSims: availableSims,
        initialSelectedSim: initialSelectedSim,
        executionHint: executionHint,
        onSimSelected: onSimSelected,
      ),
    );
  }

  @override
  State<UssdConfirmationDialog> createState() => _UssdConfirmationDialogState();
}

class _UssdConfirmationDialogState extends State<UssdConfirmationDialog> {
  late SimCardInfo? _selectedSim;

  @override
  void initState() {
    super.initState();
    _selectedSim = widget.initialSelectedSim ??
        (widget.availableSims.isNotEmpty ? widget.availableSims.first : null);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(
        widget.title,
        key: const Key('ussd_dialog_title'),
        style: theme.textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow(
              label: 'Vendor:',
              value: widget.request.vendorId,
              valueKey: const Key('ussd_dialog_vendor'),
              theme: theme,
            ),
            const SizedBox(height: 10),
            _buildDetailRow(
              label: 'PAN:',
              // Strictly display the masked PAN to prevent exposing the sensitive 16-digit PAN
              value: widget.request.maskedPan,
              valueKey: const Key('ussd_dialog_masked_pan'),
              theme: theme,
              monospace: true,
            ),
            const SizedBox(height: 10),
            _buildDetailRow(
              label: 'Amount:',
              value: '${widget.request.amountPaisa} paisa',
              valueKey: const Key('ussd_dialog_amount'),
              theme: theme,
              highlight: true,
            ),
            if (widget.availableSims.length > 1) ...[
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                'Select SIM Card:',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              ...widget.availableSims.map((sim) {
                final isSelected = _selectedSim?.subscriptionId == sim.subscriptionId;
                return InkWell(
                  key: Key('ussd_dialog_sim_${sim.simSlotIndex}'),
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    setState(() {
                      _selectedSim = sim;
                    });
                    widget.onSimSelected?.call(sim);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 20,
                          color: isSelected
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${sim.displayName} (${sim.carrierName.isNotEmpty ? sim.carrierName : "SIM ${sim.simSlotIndex + 1}"})',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight:
                                  isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
            if (widget.executionHint != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 16,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.executionHint!,
                        key: const Key('ussd_dialog_execution_hint'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      actions: [
        TextButton(
          key: const Key('ussd_dialog_cancel_button'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          key: const Key('ussd_dialog_call_button'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Call'),
        ),
      ],
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    required Key valueKey,
    required ThemeData theme,
    bool monospace = false,
    bool highlight = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.textTheme.bodySmall?.color ?? Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              key: valueKey,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                fontFamily: monospace ? 'monospace' : null,
                color: highlight
                    ? theme.colorScheme.primary
                    : theme.textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
