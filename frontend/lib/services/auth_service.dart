import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api.dart';

// Bentuk jawaban standar dari server
class ApiResult {
  final bool success;
  final String message;
  final dynamic data;

  ApiResult({required this.success, required this.message, this.data});
}

class AuthService {
  static Future<ApiResult> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));

      final json = jsonDecode(response.body);
      return ApiResult(
        success: json['success'] == true,
        message: json['message'] ?? 'Terjadi kesalahan',
        data: json['data'],
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Tidak dapat terhubung ke server',
      );
    }
  }

  static Future<ApiResult> login(String email, String password) {
    return _post('/api/auth/login', {'email': email, 'password': password});
  }

  static Future<ApiResult> register(String name, String email, String password) {
    return _post('/api/auth/register', {
      'name': name,
      'email': email,
      'password': password,
    });
  }
}