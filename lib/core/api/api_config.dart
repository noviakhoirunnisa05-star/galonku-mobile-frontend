import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String baseUrl = 'https://galonku-web-backend-production.up.railway.app/api';

 Fira
  static Map<String, String> headers({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future<void> saveSession({
    required String token,
    required Map<dynamic, dynamic> user,

  static Future saveSession({
    required String token,
    required Map user,
 main
    String? phone,
    String? address,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('user', jsonEncode(user));
 Fira
    if (phone != null) {
      await prefs.setString('user_phone', phone);
    }
    if (address != null) {

    if (phone != null && phone.isNotEmpty) {
      await prefs.setString('user_phone', phone);
    }
    if (address != null && address.isNotEmpty) {
 main
      await prefs.setString('user_address', address);
    }
  }

 Fira
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr == null || userStr.isEmpty) return null;
    return jsonDecode(userStr) as Map<String, dynamic>;
  }

  static Future<String?> getPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_phone');

  static Future getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  static Future getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('user');
    if (raw == null) return null;
    return jsonDecode(raw);
  }

  static Future getPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_phone') ?? '';
  }

  static Future getAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_address') ?? '';
  }

  static Future clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    await prefs.remove('user_phone');
    await prefs.remove('user_address');
  }

laudy
class ApiConfig {
  // Ganti dengan base URL backend Galonku kalian (contoh: http://10.0.2.2:8000/api untuk emulator Android)
  static const String baseUrl = 'http://localhost:5000/api'; // sesuaikan port backend (misal 8000, 3000, atau 5000)

  static Map<String, String> headers({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // TODO: Nanti ambil token asli dari auth_service / shared_preferences milik temanmu
  static Future<String?> getToken() async {
    return null; 
  }

import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  static const String baseUrl = 'http://localhost:5000/api';

  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
 main
  }

  static Future<String?> getAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_address');
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    await prefs.remove('user_phone');
    await prefs.remove('user_address');
  }
 Fira
}

 main
 main
}
 main
