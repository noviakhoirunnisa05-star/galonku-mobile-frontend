class DeliveryOptionModel {
  final String code; // 'dropoff' atau 'pickup'
  final String title;
  final String subtitle;
  final int shippingFee;
  final int? originalFee;
  final String etaLabel;
  final String badgeLabel;
  final String? depotInfo;

  const DeliveryOptionModel({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.shippingFee,
    this.originalFee,
    required this.etaLabel,
    required this.badgeLabel,
    this.depotInfo,
  });

  factory DeliveryOptionModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic value, {int fallback = 0}) {
      if (value is int) return value;
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value) ?? fallback;
      return fallback;
    }

    return DeliveryOptionModel(
      code: (json['code'] ?? json['type'] ?? 'dropoff').toString(),
      title: (json['title'] ?? json['name'] ?? 'Drop Off').toString(),
      subtitle: (json['description'] ?? json['subtitle'] ?? '').toString(),
      shippingFee: parseInt(json['shipping_fee'] ?? json['fee'] ?? json['ongkir']),
      originalFee: (json['original_fee'] ?? json['normal_fee']) != null
          ? parseInt(json['original_fee'] ?? json['normal_fee'])
          : null,
      etaLabel: (json['eta_label'] ?? json['estimated_time'] ?? '15-30 Mnt').toString(),
      badgeLabel: (json['badge'] ?? '').toString(),
      depotInfo: json['depot_name']?.toString(),
    );
  }
}