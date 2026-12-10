import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class ProfileService {
  static const String _localAvatarKey = 'galonku_user_avatar';

  static Future getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final token = await ApiConfig.getToken();
    final cachedUser = await ApiConfig.getUser();
    final cachedPhone = await ApiConfig.getPhone();
    final cachedAddress = await ApiConfig.getAddress();
    final savedAvatar = prefs.getString(_localAvatarKey) ?? '';

    final fallbackData = {
      'name': cachedUser?['name']?.toString() ?? 'Pengguna GalonKu',
      'phone': cachedUser?['phone']?.toString() ?? cachedPhone ?? '',
      'address': cachedUser?['address']?.toString() ??
          cachedAddress ??
          'Kost Sakura, Kamar 204, Jl. Kemang Timur No. 12',
      'avatar': savedAvatar.isNotEmpty
          ? savedAvatar
          : (cachedUser?['avatar']?.toString() ?? ''),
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
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        final serverMap = Map.from(data['user'] ?? data['data'] ?? {});
        final mergedMap = {
          'name': (serverMap['name'] ?? fallbackData['name']).toString(),
          'phone': (serverMap['phone'] ?? fallbackData['phone']).toString(),
          'address': (serverMap['address'] ?? fallbackData['address']).toString(),
          'avatar': savedAvatar.isNotEmpty
              ? savedAvatar
              : (serverMap['avatar'] ?? fallbackData['avatar']).toString(),
        };

        await ApiConfig.saveSession(
          token: token.toString(),
          user: mergedMap,
          phone: mergedMap['phone'],
          address: mergedMap['address'],
        );
        return {'success': true, 'data': mergedMap};
      }
    } catch (_) {}

    return {'success': true, 'data': fallbackData};
  }

  static Future updateProfile({
    required String name,
    required String phone,
    required String address,
    String? avatarBase64,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = await ApiConfig.getToken();
    final cachedUser = Map.from(await ApiConfig.getUser() ?? {});

    cachedUser['name'] = name;
    cachedUser['phone'] = phone;
    cachedUser['address'] = address;

    if (avatarBase64 != null && avatarBase64.isNotEmpty) {
      cachedUser['avatar'] = avatarBase64;
      await prefs.setString(_localAvatarKey, avatarBase64);
    }

    await ApiConfig.saveSession(
      token: token?.toString() ?? '',
      user: cachedUser,
      phone: phone,
      address: address,
    );

    if (token == null || token.toString().isEmpty) {
      return {'success': true, 'message': 'Perubahan profil berhasil disimpan'};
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
              if (avatarBase64 != null && avatarBase64.isNotEmpty)
                'avatar': avatarBase64,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Profil & foto berhasil diperbarui',
        };
      }
    } catch (_) {}

    return {
      'success': true,
      'message': 'Perubahan profil berhasil disimpan',
    };
  }
}