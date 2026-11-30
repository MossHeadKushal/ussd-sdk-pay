/// Represents an active cellular SIM card detected on the device (Android).
class SimCardInfo {
  /// The platform subscription ID used to route telephony requests.
  final int subscriptionId;

  /// The physical or logical SIM slot index (e.g. 0 for SIM 1, 1 for SIM 2).
  final int simSlotIndex;

  /// The user-visible display name for the SIM (e.g. "NTC Personal", "Ncell").
  final String displayName;

  /// The cellular carrier name (e.g. "Nepal Telecom", "Ncell").
  final String carrierName;

  const SimCardInfo({
    required this.subscriptionId,
    required this.simSlotIndex,
    required this.displayName,
    required this.carrierName,
  });

  /// Constructs a [SimCardInfo] from platform channel map data.
  factory SimCardInfo.fromMap(Map<dynamic, dynamic> map) {
    return SimCardInfo(
      subscriptionId: (map['subscriptionId'] as num?)?.toInt() ?? -1,
      simSlotIndex: (map['simSlotIndex'] as num?)?.toInt() ?? 0,
      displayName: map['displayName'] as String? ?? 'SIM',
      carrierName: map['carrierName'] as String? ?? '',
    );
  }

  @override
  String toString() {
    return 'SimCardInfo(slot: $simSlotIndex, name: $displayName, carrier: $carrierName, subId: $subscriptionId)';
  }
}
