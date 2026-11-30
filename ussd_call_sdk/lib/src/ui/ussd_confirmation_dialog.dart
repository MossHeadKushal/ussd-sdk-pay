import 'dart:ui';
import 'package:flutter/material.dart';

import '../config/ussd_dialog_style.dart';
import '../config/ussd_format.dart';
import '../models/sim_card_info.dart';
import '../models/ussd_payment_request.dart';
import '../services/ussd_code_builder.dart';

/// Modal dialog displayed to the user before executing the USSD payment.
///
/// Supports two distinct visual layouts via [dialogStyle]:
/// - [UssdDialogStyle.actionSheet]: Modern iOS-style action sheet / alert popup matching
///   native Apple dialer sheets. Displays "Call <code...> from", direct SIM action buttons,
///   and a Cancel button.
/// - [UssdDialogStyle.detailed]: Traditional Material 3 dialog with explicit metadata table
///   (Vendor, Masked PAN, Paisa), radio SIM selector, and Cancel/Call buttons.
class UssdConfirmationDialog extends StatefulWidget {
  /// The validated payment request data.
  final UssdPaymentRequest request;

  /// The generated USSD string to be executed.
  final String? ussdCode;

  /// Visual presentation style of the dialog. Defaults to [UssdDialogStyle.actionSheet].
  final UssdDialogStyle dialogStyle;

  /// Optional custom title for the dialog.
  final String title;

  /// Available SIM cards for selection (typically on multi-SIM Android devices).
  final List<SimCardInfo> availableSims;

  /// The initially selected SIM card.
  final SimCardInfo? initialSelectedSim;

  /// Optional hint text indicating how the USSD will be invoked
  /// (e.g. "Direct execution in app (Android)" or "Will open phone dialer").
  final String? executionHint;

  /// Callback when a SIM card is selected or tapped.
  final ValueChanged<SimCardInfo?>? onSimSelected;

  const UssdConfirmationDialog({
    super.key,
    required this.request,
    this.ussdCode,
    this.dialogStyle = UssdDialogStyle.actionSheet,
    this.title = 'Payment Confirmation',
    this.availableSims = const [],
    this.initialSelectedSim,
    this.executionHint,
    this.onSimSelected,
  });

  /// Displays the confirmation dialog modally over the current [context].
  ///
  /// Returns `true` if the user pressed [Call] / a SIM action, `false` if [Cancel] was pressed,
  /// or `null` if the dialog was dismissed by tapping outside or pressing the back button.
  static Future<bool?> show({
    required BuildContext context,
    required UssdPaymentRequest request,
    String? ussdCode,
    UssdDialogStyle dialogStyle = UssdDialogStyle.actionSheet,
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
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => UssdConfirmationDialog(
        request: request,
        ussdCode: ussdCode,
        dialogStyle: dialogStyle,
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
    if (widget.dialogStyle == UssdDialogStyle.detailed) {
      return _buildDetailedDialog(context);
    }
    return _buildActionSheetDialog(context);
  }

  /// Builds the modern iOS-style Action Sheet alert dialog matching native Apple dialer prompts.
  Widget _buildActionSheetDialog(BuildContext context) {
    final displayCode = widget.ussdCode ??
        const UssdCodeBuilder().build(
          request: widget.request,
          format: UssdFormat.withSeparator,
        );

    final sims = widget.availableSims;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Top header text
                const Text(
                  'Call',
                  key: Key('ussd_dialog_title'),
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  sims.isNotEmpty ? '$displayCode from' : displayCode,
                  key: const Key('ussd_dialog_code'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 20),

                // Direct SIM action buttons
                if (sims.isNotEmpty) ...[
                  ...sims.asMap().entries.map((entry) {
                    final index = entry.key;
                    final sim = entry.value;
                    final isPrimary = index == 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          key: Key(isPrimary
                              ? 'ussd_dialog_call_button'
                              : 'ussd_dialog_sim_${sim.simSlotIndex}'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPrimary
                                ? const Color(0xFF007AFF) // Vibrant iOS Blue
                                : const Color(0xFFE5E5EA), // Soft iOS Gray
                            foregroundColor:
                                isPrimary ? Colors.white : Colors.black,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(26),
                            ),
                          ),
                          onPressed: () {
                            widget.onSimSelected?.call(sim);
                            Navigator.of(context).pop(true);
                          },
                          child: Text(
                            sim.displayName.isNotEmpty
                                ? sim.displayName
                                : (sim.carrierName.isNotEmpty
                                    ? sim.carrierName
                                    : 'SIM ${sim.simSlotIndex + 1}'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: isPrimary ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ] else ...[
                  // Single Call button if no multi-SIM list is provided (e.g. on iOS or single-SIM)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        key: const Key('ussd_dialog_call_button'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF007AFF),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: () {
                          widget.onSimSelected?.call(null);
                          Navigator.of(context).pop(true);
                        },
                        child: const Text(
                          'Call',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],

                // Cancel button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    key: const Key('ussd_dialog_cancel_button'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE5E5EA),
                      foregroundColor: Colors.black,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the detailed Material 3 dialog with vendor, masked PAN, amount, and SIM selector.
  Widget _buildDetailedDialog(BuildContext context) {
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
                final isSelected =
                    _selectedSim?.subscriptionId == sim.subscriptionId;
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
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.5),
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
