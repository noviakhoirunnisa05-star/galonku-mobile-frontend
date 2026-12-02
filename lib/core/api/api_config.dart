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
 main
}