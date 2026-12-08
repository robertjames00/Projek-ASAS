
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api.dart';
import '../models/category.dart';
import '../models/menu.dart';
import 'auth_service.dart';

class MenuService {
  // ==========================================
  // REQUEST GET
  // ==========================================

  static Future<ApiResult> _get(
    String path,
    String token, {
    Map<String, String>? query,
  }) async {
    try {
      var uri = Uri.parse('${ApiConfig.baseUrl}$path');

      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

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

  // ==========================================
  // GET SEMUA MENU
  // ==========================================

  static Future<ApiResult> getMenus(
    String token, {
    int? categoryId,
    String? search,
  }) async {
    final query = <String, String>{};

    if (categoryId != null) {
      query['category_id'] = categoryId.toString();
    }

    if (search != null && search.trim().isNotEmpty) {
      query['search'] = search.trim();
    }

    final result = await _get(
      '/api/menus',
      token,
      query: query,
    );

    if (!result.success) return result;

    try {
      final list = (result.data as List)
          .map(
            (e) => MenuModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();

      return ApiResult(
        success: true,
        message: result.message,
        data: list,
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Data menu tidak dapat dibaca',
      );
    }
  }

  // ==========================================
  // GET KATEGORI
  // ==========================================

  static Future<ApiResult> getCategories(String token) async {
    final result = await _get(
      '/api/categories',
      token,
    );

    if (!result.success) return result;

    try {
      final list = (result.data as List)
          .map(
            (e) => CategoryModel.fromJson(
              Map<String, dynamic>.from(e),
            ),
          )
          .toList();

      return ApiResult(
        success: true,
        message: result.message,
        data: list,
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Data kategori tidak dapat dibaca',
      );
    }
  }

  // ==========================================
  // REQUEST POST DAN PUT
  // ==========================================

  static Future<ApiResult> _write(
    String method,
    String path,
    String token,
    Map<String, dynamic> data,
  ) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}$path',
      );

      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      final response = method == 'POST'
          ? await http.post(
              uri,
              headers: headers,
              body: jsonEncode(data),
            ).timeout(const Duration(seconds: 15))
          : await http.put(
              uri,
              headers: headers,
              body: jsonEncode(data),
            ).timeout(const Duration(seconds: 15));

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

  // ==========================================
  // TAMBAH MENU
  // ==========================================

  static Future<ApiResult> createMenu(
    String token,
    Map<String, dynamic> data,
  ) async {
    return _write(
      'POST',
      '/api/menus',
      token,
      data,
    );
  }

  // ==========================================
  // EDIT MENU
  // ==========================================

  static Future<ApiResult> updateMenu(
    String token,
    int id,
    Map<String, dynamic> data,
  ) async {
    return _write(
      'PUT',
      '/api/menus/$id',
      token,
      data,
    );
  }

  // ==========================================
  // HAPUS MENU
  // ==========================================

  static Future<ApiResult> deleteMenu(
    String token,
    int id,
  ) async {
    try {
      final response = await http.delete(
        Uri.parse(
          '${ApiConfig.baseUrl}/api/menus/$id',
        ),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 15));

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

    // ==========================================
  // UPLOAD FOTO MENU
  // ==========================================
  static Future<ApiResult> uploadMenuImage(
    String token,
    int id,
    String filePath,
  ) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/menus/$id/image');
      
      var request = http.MultipartRequest('POST', uri);
      
      // Menambahkan header Authorization
      request.headers['Authorization'] = 'Bearer $token';
      
      // Menambahkan file gambar. 
      // Pastikan 'image' adalah nama field yang dibaca oleh multer di backend Node.js kamu
      request.files.add(await http.MultipartFile.fromPath('image', filePath));

      // Mengirim request dan menunggu response
      final streamedResponse = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamedResponse);

      final json = jsonDecode(response.body);

      return ApiResult(
        success: json['success'] == true,
        message: json['message'] ?? 'Terjadi kesalahan saat upload',
        data: json['data'], // Biasanya backend mengembalikan URL Cloudinary di sini
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Gagal mengunggah foto: ${e.toString()}',
      );
    }
  }
}
