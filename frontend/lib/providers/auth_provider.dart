import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  String? token;
  Map<String, dynamic>? user;
  bool isLoading = false;
  bool isReady = false; // true kalau pengecekan sesi tersimpan sudah selesai

  bool get isLoggedIn => token != null;
  bool get isAdmin => user?['role'] == 'admin';

  // Dipanggil saat aplikasi dibuka: cek apakah ada token tersimpan
  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('token');
    final savedUser = prefs.getString('user');

    if (savedToken != null && savedUser != null) {
      token = savedToken;
      user = jsonDecode(savedUser);
    }
    isReady = true;
    notifyListeners();
  }

  Future<ApiResult> login(String email, String password) async {
    isLoading = true;
    notifyListeners();

    final result = await AuthService.login(email, password);

    if (result.success) {
      token = result.data['token'];
      user = Map<String, dynamic>.from(result.data['user']);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token!);
      await prefs.setString('user', jsonEncode(user));
    }

    isLoading = false;
    notifyListeners();
    return result;
  }

  Future<ApiResult> register(String name, String email, String password) {
    return AuthService.register(name, email, password);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
    token = null;
    user = null;
    notifyListeners();
  }
}