// lib/core/services/ai_service.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:galonku_mobile_frontend/core/api/api_config.dart';

/// ===== MODELS =====

class OrderCard {
  final int productId;
  final String productName;
  final int quantity;
  final num unitPrice;
  final num subtotal;
  final num deliveryFee;
  final num total;
  final String? deliveryAddress;
  final String estimatedTime;

  OrderCard({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    this.deliveryAddress,
    required this.estimatedTime,
  });

  factory OrderCard.fromJson(Map<String, dynamic> json) => OrderCard(
        productId: (json['productId'] as num?)?.toInt() ?? 1,
        productName: json['productName']?.toString() ?? '',
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        unitPrice: json['unitPrice'] as num? ?? 0,
        subtotal: json['subtotal'] as num? ?? 0,
        deliveryFee: json['deliveryFee'] as num? ?? 0,
        total: json['total'] as num? ?? 0,
        deliveryAddress: json['deliveryAddress']?.toString(),
        estimatedTime: json['estimatedTime']?.toString() ?? '',
      );
}

class AiChatResponse {
  final String type; // "TEXT" | "ORDER_CARD"
  final String reply;
  final OrderCard? orderCard;

  AiChatResponse({required this.type, required this.reply, this.orderCard});

  bool get isOrderCard => type == 'ORDER_CARD' && orderCard != null;

  factory AiChatResponse.fromJson(Map<String, dynamic> json) => AiChatResponse(
        type: json['type']?.toString() ?? 'TEXT',
        reply: json['reply']?.toString() ?? '',
        orderCard: json['orderCard'] is Map<String, dynamic>
            ? OrderCard.fromJson(json['orderCard'])
            : null,
      );
}

class GalonScanResult {
  final String brand;
  final String condition; // "Layak" | "Rusak" | "Kosong"
  final String notes;

  GalonScanResult({
    required this.brand,
    required this.condition,
    required this.notes,
  });

  factory GalonScanResult.fromJson(Map<String, dynamic> json) =>
      GalonScanResult(
        brand: json['brand']?.toString() ?? 'Tidak Diketahui',
        condition: json['condition']?.toString() ?? 'Layak',
        notes: json['notes']?.toString() ?? '',
      );
}

/// ===== SERVICE =====

class AiService {
  // Ganti key ini kalau di auth_service.dart kamu menyimpan token dengan key lain
  static const String _tokenKey = 'token';

  Future<Map<String, String>> _headers({bool json = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_tokenKey);
    return {
      if (json) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// POST /api/ai/chat
  Future<AiChatResponse> chat(String message) async {
    final text = message.trim();
    if (text.isEmpty) throw Exception('Pesan tidak boleh kosong');

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/ai/chat'),
            headers: await _headers(),
            body: jsonEncode({'message': text}),
          )
          .timeout(const Duration(seconds: 30));

      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && body['success'] == true) {
        return AiChatResponse.fromJson(body['data'] as Map<String, dynamic>);
      }
      throw Exception(body['message'] ?? 'Gagal memproses chat AI');
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server');
    } on TimeoutException {
      throw Exception('Server terlalu lama merespons');
    }
  }

  /// POST /api/ai/scan (multipart, field name: "image")
  Future<GalonScanResult> scanGalon(File imageFile) async {
    try {
      final headers = await _headers(json: false);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/ai/scan'),
      )
        ..headers.addAll(headers)
        ..files.add(await http.MultipartFile.fromPath(
          'image', // harus sama dengan upload.single('image') di backend
          imageFile.path,
          contentType: MediaType('image', 'jpeg'),
        ));

      final streamed =
          await request.send().timeout(const Duration(seconds: 60));
      final response = await http.Response.fromStream(streamed);
      final body = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && body['success'] == true) {
        return GalonScanResult.fromJson(body['data'] as Map<String, dynamic>);
      }
      throw Exception(body['message'] ?? 'Gagal memproses gambar AI');
    } on SocketException {
      throw Exception('Tidak dapat terhubung ke server');
    } on TimeoutException {
      throw Exception('Server terlalu lama merespons');
    }
  }
}