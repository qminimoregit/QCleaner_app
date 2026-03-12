import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:employee/controllers/auth_controller.dart';
import 'package:get/get.dart';

class ProductRequestService {
  static const String _baseUrl = 'https://clean.qldqualityclean.com.au/api';

  Future<List<dynamic>> getAvailableProductsForJob(int jobId, String jobType) async {
    final token = Get.find<AuthController>().token;
    final response = await http.get(
      Uri.parse('$_baseUrl/jobs/$jobType/$jobId/products'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['data'] as List;
    } else {
      throw Exception('Failed to load products');
    }
  }

  Future<bool> submitProductRequest({
    required int jobId,
    required String jobType,
    required List<Map<String, dynamic>> requests,
  }) async {
    final token = Get.find<AuthController>().token;
    final response = await http.post(
      Uri.parse('$_baseUrl/jobs/$jobType/$jobId/product-requests'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: json.encode({'requests': requests}),
    );

    return response.statusCode == 200;
  }
}
