import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api.dart';
import '../models/cart_item.dart';
import '../models/order.dart';
import 'auth_service.dart';
import 'package:flutter/foundation.dart';

class OrderService {
  static Future<ApiResult> _request(
    String method,
    String path,
    String token, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}$path');

      final headers = {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      };

      http.Response response;

      if (method == 'POST') {
        response = await http
            .post(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 15));
      } else if (method == 'PATCH') {
        response = await http
            .patch(uri, headers: headers, body: jsonEncode(body ?? {}))
            .timeout(const Duration(seconds: 15));
      } else {
        response = await http
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 15));
      }

      final json = jsonDecode(response.body);

      // === TAMBAHAN UNTUK MELIHAT LOG DI TERMINAL ===
      debugPrint('=====================================');
      debugPrint('API PATH: $path');
      debugPrint('STATUS CODE: ${response.statusCode}');
      debugPrint('RESPON BODY: ${response.body}');
      debugPrint('=====================================');
      // ===============================================

      return ApiResult(
        success: json['success'] == true,
        message: json['message'] ?? 'Terjadi kesalahan',
        data: json['data'],
      );
    } catch (e) {
      debugPrint('Error OrderService: $e');
      return ApiResult(
        success: false,
        message: 'Tidak dapat terhubung ke server: $e',
      );
    }
  }

  // CUSTOMER: membuat pesanan
  static Future<ApiResult> createOrder(
    String token, {
    required int tableNumber,
    String? notes,
    required List<CartItem> items,
  }) {
    final body = <String, dynamic>{
      'table_number': tableNumber,
      'items': items.map((e) => e.toJson()).toList(),
    };

    if (notes != null && notes.trim().isNotEmpty) {
      body['notes'] = notes.trim();
    }

    return _request('POST', '/api/orders', token, body: body);
  }

  // CUSTOMER: melihat riwayat pesanan sendiri
  static Future<ApiResult> getMyOrders(String token) async {
    final result = await _request('GET', '/api/orders/my', token);

    if (!result.success) return result;

    try {
      final list = (result.data as List)
          .map((e) => OrderModel.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList();

      return ApiResult(
        success: true,
        message: result.message,
        data: list,
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Data pesanan tidak dapat dibaca',
      );
    }
  }

  // ADMIN: melihat semua pesanan pelanggan
  static Future<ApiResult> getAllOrders(String token) async {
    final result = await _request('GET', '/api/orders', token);

    if (!result.success) return result;

    try {
      final list = (result.data as List)
          .map((e) => OrderModel.fromJson(
                Map<String, dynamic>.from(e),
              ))
          .toList();

      return ApiResult(
        success: true,
        message: result.message,
        data: list,
      );
    } catch (e) {
      return ApiResult(
        success: false,
        message: 'Data pesanan tidak dapat dibaca',
      );
    }
  }

  // ADMIN: mengubah status pesanan
  static Future<ApiResult> updateOrderStatus(
    String token,
    int orderId,
    String status,
  ) {
    return _request(
      'PATCH',
      '/api/orders/$orderId/status',
      token,
      body: {'status': status},
    );
  }

  // CUSTOMER: membatalkan pesanan
  static Future<ApiResult> cancelOrder(
    String token,
    int orderId,
  ) {
    return _request(
      'PATCH',
      '/api/orders/$orderId/cancel',
      token,
    );
  }
}