import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CartService {
  static const String _localCartKey = 'local_cart_items';

  static Future _getLocalCart() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localCartKey);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List;
    return decoded.map((e) => Map.from(e as Map)).toList();
  }

  static Future _saveLocalCart(List items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localCartKey, jsonEncode(items));
  }

  static Future getCart() async {
    final localItems = await _getLocalCart();
    return {'success': true, 'items': localItems};
  }

  static Future addToCart({
    required String productId,
    required String name,
    required int price,
    int qty = 1,
    String? image,
    String? variant,
  }) async {
    final List items = await _getLocalCart();

    final index = items.indexWhere(
      (item) =>
          item['productId']?.toString() == productId &&
          (item['variant']?.toString() ?? '') == (variant ?? ''),
    );

    if (index != -1) {
      items[index]['qty'] = (items[index]['qty'] as int? ?? 1) + qty;
    } else {
      items.add({
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'productId': productId,
        'name': name,
        'price': price,
        'qty': qty,
        'image': image ?? 'assets/images/Aqua.png',
        'variant': variant ?? 'Isi Ulang',
        'selected': true,
      });
    }
    await _saveLocalCart(items);

    return {
      'success': true,
      'message': 'Produk ditambahkan ke keranjang',
      'items': items,
    };
  }

  static Future updateQty({
    required String itemId,
    required int qty,
  }) async {
    final List items = await _getLocalCart();

    if (qty <= 0) {
      items.removeWhere((item) => item['id']?.toString() == itemId);
    } else {
      final index = items.indexWhere((item) => item['id']?.toString() == itemId);
      if (index != -1) {
        items[index]['qty'] = qty;
      }
    }
    await _saveLocalCart(items);

    return {'success': true, 'items': items};
  }

  static Future removeItem(String itemId) async {
    final List items = await _getLocalCart();
    items.removeWhere((item) => item['id']?.toString() == itemId);
    await _saveLocalCart(items);

    return {'success': true, 'items': items};
  }

  static Future clearCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_localCartKey);
  }
}