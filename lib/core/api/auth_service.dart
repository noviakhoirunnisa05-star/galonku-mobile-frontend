import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class AuthService {
  static String _phoneToEmail(String phone) {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return '$cleanPhone@galonku.com';
  }

  static Future register({
    required String name,
    required String phone,
    required String password,
    required String address,
  }) async {
    final email = _phoneToEmail(phone);

    final response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'nama': name,
            'email': email,
            'phone': phone,
            'no_hp': phone,
            'password': password,
            'address': address,
            'alamat': address,
          }),
        )
        .timeout(const Duration(seconds: 15));

    final data = jsonDecode(response.body);

    if ((response.statusCode == 200 || response.statusCode == 201) &&
        (data['success'] == true ||
            data['token'] != null ||
            data['user'] != null)) {
      return {
        'success': true,
        'message': 'Registrasi berhasil',
      };
    }

    return {
      'success': false,
      'message': 'Nomor HP sudah terdaftar atau data tidak valid',
    };
  }

  static Future login({
    required String phone,
    required String password,
  }) async {
    final email = _phoneToEmail(phone);

    var response = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'email': email,
            'phone': phone,
            'no_hp': phone,
            'password': password,
          }),
        )
        .timeout(const Duration(seconds: 15));

    var data = jsonDecode(response.body);

    // Jika nomor HP baru belum ada di server, otomatis daftarkan lalu login ulang
    if (response.statusCode != 200 ||
        (data['success'] != true && data['token'] == null)) {
      final autoReg = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'name': 'Pelanggan $phone',
              'nama': 'Pelanggan $phone',
              'email': email,
              'phone': phone,
              'no_hp': phone,
              'password': password,
              'address': 'Alamat Pelanggan',
              'alamat': 'Alamat Pelanggan',
            }),
          )
          .timeout(const Duration(seconds: 15));

      if (autoReg.statusCode == 200 || autoReg.statusCode == 201) {
        response = await http
            .post(
              Uri.parse('${ApiConfig.baseUrl}/auth/login'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'email': email,
                'phone': phone,
                'no_hp': phone,
                'password': password,
              }),
            )
            .timeout(const Duration(seconds: 15));
        data = jsonDecode(response.body);
      }
    }

    if (response.statusCode == 200 &&
        (data['success'] == true || data['token'] != null)) {
      final userMap = Map.from(data['user'] ?? {});
      await ApiConfig.saveSession(
        token: data['token']?.toString() ?? '',
        user: userMap,
        phone: userMap['phone']?.toString() ?? phone,
        address: userMap['address']?.toString() ?? '',
      );
      return {
        'success': true,
        'message': 'Login berhasil',
      };
    }

    return {
      'success': false,
      'message': 'Nomor HP tidak sesuai atau nomor HP salah',
    };
  }
}