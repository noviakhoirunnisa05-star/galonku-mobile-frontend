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
    final user = await ApiConfig.getUser();

    final formattedItems = items.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = Map.from(entry.value as Map);
      final rawId = item['productId'] ?? item['id'];
      final parsedId = int.tryParse(rawId?.toString() ?? '') ?? (idx + 1);
      return {
        'productId': parsedId,
        'title': item['title'] ?? item['name'] ?? 'Galon Air',
        'quantity': item['qty'] ?? item['quantity'] ?? 1,
        'price': item['unitPrice'] ?? item['unit_price'] ?? item['price'] ?? 20000,
      };
    }).toList();

    final localOrderPayload = {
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
      'status': paymentMethod == 'cod' ? 'DIPROSES' : 'MENUNGGU_PEMBAYARAN',
      'created_at': DateTime.now().toIso8601String(),
    };

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localOrdersKey);
    final List localOrders = raw != null && raw.isNotEmpty
        ? (jsonDecode(raw) as List).map((e) => Map.from(e as Map)).toList()
        : [];
    localOrders.insert(0, localOrderPayload);
    await prefs.setString(_localOrdersKey, jsonEncode(localOrders));

    if (token != null && token.toString().isNotEmpty) {
      try {
        final serverPayload = {
          'items': formattedItems
              .map((e) => {
                    'productId': e['productId'],
                    'quantity': e['quantity'],
                  })
              .toList(),
          'delivery_address': '$addressTitle, $addressDetail',
          'delivery_method': deliveryMethod,
          'notes': notes ?? '',
          'payment_method': paymentMethod,
          'customer_name': user?['name'] ?? 'Pelanggan GalonKu',
          'customer_email': user?['email'] ?? 'customer@galonku.id',
        };

        final response = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/orders'),
              headers: ApiConfig.headers(token: token),
              body: jsonEncode(serverPayload),
            )
            .timeout(const Duration(seconds: 15));

        final data = jsonDecode(response.body);
        if ((response.statusCode == 200 || response.statusCode == 201) &&
            data['success'] == true) {
          return {
            'success': true,
            'message': data['message'] ?? 'Pesanan berhasil dibuat di server',
            'order': data['data'] ?? localOrderPayload,
          };
        }
      } catch (_) {}
    }

    return {
      'success': true,
      'message': 'Pesanan berhasil dicatat',
      'order': localOrderPayload,
    };
  }

  static Future<List> getOrders() async {
    final token = await ApiConfig.getToken();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localOrdersKey);
    final List localOrders = raw != null && raw.isNotEmpty
        ? (jsonDecode(raw) as List).map((e) => Map.from(e as Map)).toList()
        : [];

    if (token != null && token.isNotEmpty) {
      try {
        final response = await http
            .get(
              Uri.parse('${ApiConfig.baseUrl}/orders/my-orders'),
              headers: ApiConfig.headers(token: token),
            )
            .timeout(const Duration(seconds: 12));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] == true && data['data'] is List) {
            final serverList = (data['data'] as List)
                .map((e) => Map.from(e as Map))
                .toList();
            if (serverList.isNotEmpty) return serverList;
          }
        }
      } catch (_) {}
    }

    return localOrders;
  }
}