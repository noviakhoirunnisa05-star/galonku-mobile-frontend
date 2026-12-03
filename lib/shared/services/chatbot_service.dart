import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../core/api/api_config.dart';
import '../models/chat_message_model.dart';

class ChatbotService {
  /// Mengirim pesan user ke backend AI Chatbot dan mengembalikan balasan bot
  static Future<ChatMessageModel> sendMessage(String message) async {
    try {
      final token = await ApiConfig.getToken();
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/chatbot'),
            headers: ApiConfig.headers(token: token),
            body: jsonEncode({
              'message': message,
            }),
          )
          .timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        final payload = data is Map<String, dynamic> && data.containsKey('data')
            ? data['data']
            : data;

        return ChatMessageModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: (payload['reply'] ??
                  payload['response'] ??
                  payload['message'] ??
                  'Maaf, saya belum bisa memproses pesan tersebut.')
              .toString(),
          isUser: false,
          timestamp: DateTime.now(),
          quickReplies: payload['quick_replies'] != null
              ? List<String>.from(payload['quick_replies'])
              : null,
        );
      } else {
        return ChatMessageModel(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: data['message'] ?? 'Gagal terhubung ke server AI (${response.statusCode}).',
          isUser: false,
          timestamp: DateTime.now(),
        );
      }
    } catch (e) {
      return ChatMessageModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: 'Tidak dapat terhubung ke server GalonKu. Pastikan backend sudah berjalan.',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }
  }

  /// Mengambil riwayat percakapan user dari backend (opsional)
  static Future<List<ChatMessageModel>> getChatHistory() async {
    try {
      final token = await ApiConfig.getToken();
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/chatbot/history'),
            headers: ApiConfig.headers(token: token),
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> list = data is List ? data : (data['data'] ?? []);
        return list.map((item) => ChatMessageModel.fromJson(item)).toList();
      }
      return [];
    } catch (_) {
      return [];
    }
  }
}