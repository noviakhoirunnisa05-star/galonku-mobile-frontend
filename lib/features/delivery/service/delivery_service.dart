import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/api/api_config.dart';
import '../models/delivery_method_model.dart';

class DeliveryService {
  static const List<DeliveryOptionModel> fallbackOptions = [
    DeliveryOptionModel(
      code: 'dropoff',
      title: 'Drop Off (Diantar Kurir)',
      subtitle:
          'Kurir GalonKu akan mengantar langsung sampai depan pintu kamar atau rumah Anda.',
      shippingFee: 0,
      originalFee: 5000,
      etaLabel: '15-30 Mnt',
      badgeLabel: 'Paling Praktis',
    ),
    DeliveryOptionModel(
      code: 'pickup',
      title: 'Pick Up (Ambil Sendiri)',
      subtitle:
          'Ambil langsung galon di depot resmi GalonKu terdekat dari lokasi Anda kapan saja.',
      shippingFee: 0,
      etaLabel: 'Siap 10 Mnt',
      badgeLabel: '',
      depotInfo: 'Depot Kebayoran (450m)',
    ),
  ];

  Future<List<DeliveryOptionModel>> fetchDeliveryOptions({String? token}) async {
    try {
      final base = ApiConfig.baseUrl.endsWith('/')
          ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
          : ApiConfig.baseUrl;
      final uri = Uri.parse('$base/delivery-options');
      final response = await http
          .get(uri, headers: ApiConfig.headers(token: token))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        dynamic rawSource = decoded;
        if (decoded is Map<String, dynamic>) {
          rawSource = decoded['data'] ??
              decoded['options'] ??
              decoded['delivery_methods'];
        }

        if (rawSource is List && rawSource.isNotEmpty) {
          final List<DeliveryOptionModel> results = [];
          for (final dynamic item in rawSource) {
            if (item is Map<String, dynamic>) {
              results.add(DeliveryOptionModel.fromJson(item));
            } else if (item is Map) {
              results.add(
                DeliveryOptionModel.fromJson(Map<String, dynamic>.from(item)),
              );
            }
          }
          if (results.isNotEmpty) {
            return results;
          }
        }
      }
    } catch (_) {
      // Gunakan fallbackOptions agar UI tetap berjalan saat endpoint belum siap/offline
    }

    return fallbackOptions;
  }
}