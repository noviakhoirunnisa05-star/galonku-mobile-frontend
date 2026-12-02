import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class OrderService {
  static const String _localOrdersKey = 'local_orders_history';

  static Future createOrder({
    required List items,
    required String deliveryMethod,
    required int deliveryFee,
    required String paymentMethod,
    required String addressTitle,
    required String addressDetail,
    required int subtotal,
    required int totalAmount,
    String? notes,
  }) async {
    final token = await ApiConfig.getToken();

    final formattedItems = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = Map.from(entry.value as Map);
      final rawId = item['productId'] ?? item['id'];
      final parsedId = int.tryParse(rawId?.toString() ?? '') ?? (idx + 1);
      return {
        'productId': parsedId,
        'quantity': item['qty'] ?? item['quantity'] ?? 1,
        'price': item['unit_price'] ?? item['price'] ?? 20000,
      };
    }).toList();

    final orderPayload = {
      'id': 'ORD-${DateTime.now().millisecondsSinceEpoch}',
      'items': formattedItems,
      'delivery_method': deliveryMethod,
      'delivery_fee': deliveryFee,
      'payment_method': paymentMethod,
      'address_title': addressTitle,
      'address_detail': addressDetail,
      'subtotal': subtotal,
      'total_amount': totalAmount,
      'notes': notes ?? '',
      'status': 'pending',
      'created_at': DateTime.now().toIso8601String(),
    };

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localOrdersKey);
    final List localOrders = raw != null && raw.isNotEmpty
        ? (jsonDecode(raw) as List).map((e) => Map.from(e as Map)).toList()
        : [];
    localOrders.insert(0, orderPayload);
    await prefs.setString(_localOrdersKey, jsonEncode(localOrders));

    if (token != null && token.toString().isNotEmpty) {
      try {
        final response = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/orders'),
              headers: {
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
              body: jsonEncode({'items': formattedItems}),
            )
            .timeout(const Duration(seconds: 15));

        final data = jsonDecode(response.body);
        if ((response.statusCode == 200 || response.statusCode == 201) &&
            data['success'] == true) {
          return {
            'success': true,
            'message': data['message'] ?? 'Pesanan berhasil dibuat di server',
            'order': data['data'] ?? orderPayload,
          };
        }
      } catch (_) {}
    }

    return {
      'success': true,
      'message': 'Pesanan berhasil dibuat secara lokal',
      'order': orderPayload,
    };
  }
}