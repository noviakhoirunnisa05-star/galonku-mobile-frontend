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
}