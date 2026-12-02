import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ProfileService {
  static Future getProfile() async {
    final token = await ApiConfig.getToken();
    final cachedUser = await ApiConfig.getUser();
    final cachedPhone = await ApiConfig.getPhone();
    final cachedAddress = await ApiConfig.getAddress();

    final fallbackData = {
      'name': cachedUser?['name']?.toString() ?? 'Pengguna GalonKu',
      'phone': cachedUser?['phone']?.toString() ?? cachedPhone,
      'address': cachedUser?['address']?.toString() ?? cachedAddress,
      'avatar': cachedUser?['avatar']?.toString() ?? '',
    };

    if (token == null || token.toString().isEmpty) {
      return {'success': true, 'data': fallbackData};
    }

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/auth/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        final userMap = Map.from(data['user'] ?? data['data'] ?? fallbackData);
        await ApiConfig.saveSession(
          token: token.toString(),
          user: userMap,
          phone: userMap['phone']?.toString(),
          address: userMap['address']?.toString(),
        );
        return {'success': true, 'data': userMap};
      }
    } catch (_) {}

    return {'success': true, 'data': fallbackData};
  }

  static Future updateProfile({
    required String name,
    required String phone,
    required String address,
  }) async {
    final token = await ApiConfig.getToken();
    final cachedUser = Map.from(await ApiConfig.getUser() ?? {});

    cachedUser['name'] = name;
    cachedUser['phone'] = phone;
    cachedUser['address'] = address;

    await ApiConfig.saveSession(
      token: token?.toString() ?? '',
      user: cachedUser,
      phone: phone,
      address: address,
    );

    if (token == null || token.toString().isEmpty) {
      return {'success': true, 'message': 'Profil tersimpan di sesi lokal'};
    }

    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/auth/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'name': name,
              'phone': phone,
              'address': address,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Profil berhasil diperbarui di server',
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Gagal memperbarui profil ke server',
      };
    } catch (_) {
      return {
        'success': true,
        'message': 'Profil disimpan secara lokal (cek koneksi server)',
      };
    }
  }
}