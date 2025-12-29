import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/api_constants.dart';

class AuthService {
  Future<void> register({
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
  }) async {
    final url = Uri.parse('$baseUrl/register');

    final body = {
      'name': name,
      'email': email,
      'password': password,
      'role': role,
      'phone': phone ?? '',
    };

    if (role == 'user' && age != null && age.isNotEmpty) {
      body['age'] = age;
    } else if (role == 'owner') {
      body['extra'] = extra ?? ''; // Laravel expects 'extra' as futsal_name
      body['location'] = location ?? '';
      body['lat'] = lat.toString();
      body['lng'] = lng.toString();
    } else if (role == 'organizer' && extra != null) {
      body['extra'] = extra; // Laravel expects 'extra' as organization
    }

    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode(body),
    );

    if (response.statusCode != 201) {
      print("RESPONSE BODY: ${response.body}");

      final data = jsonDecode(response.body);
      if (data['errors'] != null) {
        final firstError = (data['errors'] as Map).values.first[0];
        throw Exception(firstError);
      } else {
        throw Exception(data['message'] ?? 'Registration failed');
      }
    }
  }

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/login');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final token = data['token'];
      final user = data['user'];
      final role = user['role'];

      // Store token and name in shared preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setString('name', user['name'] ?? '');

      return role;
    } else {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Login failed');
    }
  }

  Future<Map<String, dynamic>?> loginAndGetUser({
    required String email,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/login');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final token = data['token'];
      final user = data['user'];
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setString('name', user['name'] ?? '');
      return user;
    } else {
      final data = jsonDecode(response.body);
      throw Exception(data['error'] ?? 'Login failed');
    }
  }

  Future<void> logout() async {
    final url = Uri.parse('$baseUrl/logout');

    // Retrieve token from shared preferences
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) {
      throw Exception('No token found');
    }

    // Send token in the Authorization header
    final response = await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token', // Pass token here
      },
    );

    if (response.statusCode == 200) {
      // If the response is successful, clear the token from shared preferences
      await prefs.remove('token');

      //   await prefs.remove('name');
      // await prefs.remove('futsal_name');
      // await prefs.remove('futsal_id');
      // await prefs.remove('ground_id');
      // await prefs.remove('owner_id');
    } else {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Logout failed');
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }
}
