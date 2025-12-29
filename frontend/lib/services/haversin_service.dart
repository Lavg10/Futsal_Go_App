import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';

class APIService {
  Future<double?> haversine({
    required double lat1,
    required double lon1,
    required double lat2,
    required double lon2,
  }) async {
    final url = Uri.parse('$baseUrl/calculate-distance');

    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'lat1': lat1,
        'lon1': lon1,
        'lat2': lat2,
        'lon2': lon2,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['distance_km'];
    } else {
      print('Error: ${response.statusCode}');
      print('Message: ${response.body}');
      return null;
    }
  }
}
