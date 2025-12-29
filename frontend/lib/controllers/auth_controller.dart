import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AuthController {
  final AuthService _authService = AuthService();

  Future<void> register({
    required BuildContext context,
    required String name,
    required String email,
    required String password,
    required String role,
    String? extra,
    String? phone,
    String? age,
    String? location,
    double? lat,
    double? lng,
    required VoidCallback onSuccess,
    required Function(String) onError,
  }) async {
    try {
      await _authService.register(
        name: name,
        email: email,
        password: password,
        role: role,
        extra: extra,
        phone: phone,
        age: age,
        location: location,
        lat: lat,
        lng: lng,
      );
      onSuccess();
    } catch (e) {
      onError(e.toString());
    }
  }

  Future<void> login({
    required BuildContext context,
    required String email,
    required String password,
    required Function(String role) onSuccess,
    required Function(String) onError,
  }) async {
    try {
      final role = await _authService.login(email: email, password: password);
      onSuccess(role);
    } catch (e) {
      onError(e.toString());
    }
  }
}
