import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import '../../features/dashboard/models/dashboard_model.dart';

class DashboardService {
  Future<List<ProductModel>> fetchProducts() async {
    final token = await ApiConfig.getToken();
    final url = Uri.parse('${ApiConfig.baseUrl}/products'); // Sesuaikan endpoint backend

    final response = await http.get(
      url,
      headers: ApiConfig.headers(token: token),
    );

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      // Sesuaikan key list data dari backend, misalnya decoded['data'] atau langsung decoded
      final List<dynamic> dataList = decoded is List ? decoded : (decoded['data'] ?? []);
      return dataList.map((item) => ProductModel.fromJson(item)).toList();
    } else {
      throw Exception('Gagal memuat data dashboard (${response.statusCode})');
    }
  }
}