import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:math';
import '../constants/api_constants.dart';

class ApiService {
  // Organizer: Delete a team from a tournament
  static Future<bool> deleteTeam(int teamId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.delete(
      Uri.parse('$baseUrl/teams/$teamId'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    return res.statusCode == 200;
  }

  // Fetch recommended futsals for the logged-in user
  static Future<List<dynamic>> fetchRecommendedFutsals() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/recommend/futsals'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return data['recommendations'] ?? [];
    } else {
      throw Exception('Failed to load recommended futsals');
    }
  }

  // Fetch fixtures for a tournament
  static Future<List<dynamic>> fetchFixtures(int tournamentId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/tournaments/$tournamentId/fixtures'),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load fixtures');
    }
  }

  // Generate knockout fixtures for a tournament
  static Future<List<dynamic>> generateFixtures(int tournamentId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/tournaments/$tournamentId/generate-fixtures'),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body)['fixtures'];
    } else {
      throw Exception('Failed to generate fixtures');
    }
  }

  // Fetch all teams registered for a tournament (booking)
  static Future<List<dynamic>> fetchTeamsForTournament(int tournamentId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/tournaments/$tournamentId/teams'),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      return [];
    }
  }

  // Organizer: Fetch all tournament bookings made by this user
  static Future<List<dynamic>> fetchOrganizerTournamentHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final url = '$baseUrl/organizer/tournaments';
    final res = await http.get(
      Uri.parse(url),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    print('[DEBUG] GET $url');
    print('[DEBUG] Status: \\${res.statusCode}');
    print('[DEBUG] Body: \\${res.body}');
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      // Optionally, print the error for debugging
      throw Exception(
        'Failed to load tournament bookings (status: \\${res.statusCode})',
      );
    }
  }

  // Fetch upcoming tournaments for a futsal (public)
  static Future<List<dynamic>> fetchFutsalTournaments(String futsalId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/futsals/$futsalId/tournaments'),
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load tournaments');
    }
  }

  // Fetch upcoming tournaments for a ground (public)
  static Future<List<dynamic>> fetchGroundTournaments(String groundId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/public/grounds/$groundId/tournaments'),
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load tournaments');
    }
  }

  // Add a tournament booking (for organizer)
  static Future<Map<String, dynamic>> addTournamentBooking(
    Map<String, dynamic> bookingData,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/tournaments/book'),
      headers: {
        HttpHeaders.authorizationHeader: 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(bookingData),
    );
    if (res.statusCode == 200 || res.statusCode == 201) {
      return {'success': true};
    } else if (res.statusCode == 409) {
      // Booking conflict (pending/accepted)
      final body = jsonDecode(res.body);
      return {'success': false, 'error': body['error'] ?? 'Booking conflict'};
    } else {
      return {
        'success': false,
        'error': 'Failed to create tournament booking.',
      };
    }
  }

  // Fetch user booking history (recent first)
  static Future<List<dynamic>> fetchUserBookingHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/user/bookings/history'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load booking history');
    }
  }

  // Update ground details (PUT /grounds/{id})
  static Future<bool> updateGround(
    String groundId,
    Map<String, dynamic> data,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.put(
      Uri.parse('$baseUrl/grounds/$groundId'),
      headers: {
        HttpHeaders.authorizationHeader: 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(data),
    );
    return res.statusCode == 200;
  }

  // Owner: Fetch all bookings for this owner's futsal
  Future<List<dynamic>> fetchOwnerBookings(String futsalId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/owner/bookings?futsal_id=$futsalId'),
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load owner bookings');
    }
  }

  // Owner: Accept or reject a booking
  Future<bool> updateOwnerBookingStatus(String bookingId, String status) async {
    final res = await http.patch(
      Uri.parse('$baseUrl/owner/bookings/$bookingId/status'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'status': status}),
    );
    return res.statusCode == 200;
  }

  static Future<List<dynamic>> fetchGrounds() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/grounds'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    return json.decode(res.body);
  }

  static Future<bool> addGround(Map<String, dynamic> groundData) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/grounds'),
      headers: {
        HttpHeaders.authorizationHeader: 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(groundData),
    );
    print('Add Ground Response: ${res.statusCode}');
    print('Add Ground Body: ${res.body}');
    if (res.statusCode == 200) {
      return true;
    } else {
      // Optionally, you can show error to user here
      return false;
    }
  }

  static Future<bool> updateBookingStatus(String id, String status) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.put(
      Uri.parse('$baseUrl/bookings/$id/status'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
      body: {'status': status},
    );
    return res.statusCode == 200;
  }

  static Future<List<dynamic>> fetchBookingsByStatus(String status) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/bookings/$status'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    return json.decode(res.body);
  }

  static Future<List<dynamic>> fetchUpcomingTournaments() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/tournaments/upcoming'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    return json.decode(res.body);
  }

  static Future<String?> uploadImage(File file) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
    request.headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
    request.files.add(await http.MultipartFile.fromPath('image', file.path));

    final response = await request.send();
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      final data = json.decode(respStr);
      return data['url'];
    }
    return null;
  }

  // Public: Fetch all futsals (for user dashboard)
  static Future<List<dynamic>> fetchAllFutsals() async {
    final res = await http.get(Uri.parse('$baseUrl/public/futsals'));
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load futsals');
    }
  }

  // Public: Fetch all grounds for a futsal (for futsal detail page)
  static Future<List<dynamic>> fetchFutsalGrounds(String futsalId) async {
    final res = await http.get(
      Uri.parse('$baseUrl/public/futsals/$futsalId/grounds'),
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load grounds');
    }
  }

  // Get all bookings for a ground on a date
  static Future<List<dynamic>> fetchGroundBookings(
    String groundId,
    String date,
  ) async {
    final res = await http.get(
      Uri.parse('$baseUrl/public/grounds/$groundId/bookings?date=$date'),
    );
    print('Bookings API response: \\${res.statusCode} \\${res.body}');
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load bookings');
    }
  }

  // Book a ground for a date and time slot
  static Future<Map<String, dynamic>> bookGround({
    required String groundId,
    required String date,
    required String timeSlot,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/public/grounds/$groundId/book'),
      headers: {
        HttpHeaders.authorizationHeader: 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'date': date, 'time_slot': timeSlot}),
    );
    try {
      return json.decode(res.body);
    } catch (_) {
      return {'error': 'Invalid response'};
    }
  }

  // Get current user id from shared preferences
  static Future<String> getCurrentUserId() async {
    // No longer needed: user_id is set server-side
    return '';
  }

  // Haversine formula: returns distance in kilometers
  static double haversine(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371; // km
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a =
        (sin(dLat / 2) * sin(dLat / 2)) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            (sin(dLon / 2) * sin(dLon / 2));
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadius * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180);

  // Advance winner for a fixture
  static Future<void> advanceWinner(int fixtureId, int winnerId) async {
    final res = await http.post(
      Uri.parse('$baseUrl/fixtures/$fixtureId/advance/$winnerId'),
      headers: {'Accept': 'application/json'},
    );
    if (res.statusCode != 200) {
      String errorMsg = 'Failed to advance winner';
      try {
        final data = jsonDecode(res.body);
        if (data is Map && data['error'] != null) {
          errorMsg = data['error'];
        }
      } catch (_) {}
      throw Exception(errorMsg);
    }
  }

  // Check if user already registered for a tournament
  static Future<bool> isUserRegisteredForTournament(int tournamentId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/tournaments/$tournamentId/is-registered'),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return data['registered'] == true;
    } else {
      return false;
    }
  }

  static Future<List<dynamic>> getAllUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/admin/users'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load users');
    }
  }

  static Future<bool> deleteUser(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.delete(
      Uri.parse('$baseUrl/admin/users/$userId'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    return res.statusCode == 200;
  }

  static Future<bool> logout() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token == null) return false;

    final res = await http.post(
      Uri.parse('$baseUrl/logout'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
    );

    if (res.statusCode == 200) {
      await prefs.remove('token');
      return true;
    }
    return false;
  }

  // --- Rating API ---
  static Future<double> getFutsalAverageRating(dynamic futsalId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/users/$futsalId/average-rating'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return double.tryParse(data['average'].toString()) ?? 0;
    } else {
      throw Exception('Failed to fetch average rating');
    }
  }

  static Future<int?> getFutsalUserRating(dynamic futsalId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/users/$futsalId/my-rating'),
      headers: {
        'Accept': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
    );
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return data['rating'] != null
          ? int.tryParse(data['rating'].toString())
          : null;
    } else {
      throw Exception('Failed to fetch user rating');
    }
  }

  static Future<double> rateFutsal(dynamic futsalId, int rating) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/users/$futsalId/rate'),
      headers: {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: json.encode({'rating': rating}),
    );
    if (res.statusCode == 200) {
      final data = json.decode(res.body);
      return double.tryParse(data['average'].toString()) ?? 0;
    } else {
      print('[RATE FUTSAL ERROR] Status: ${res.statusCode}');
      print('[RATE FUTSAL ERROR] Body: ${res.body}');
      throw Exception('Failed to rate futsal');
    }
  }

  static Future<List<dynamic>> getAllBookings() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/admin/bookings'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load bookings');
    }
  }

  // Fetch all matches for a tournament
  static Future<List<dynamic>> fetchTournamentMatches(int tournamentId) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.get(
      Uri.parse('$baseUrl/tournaments/$tournamentId/matches'),
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to load matches');
    }
  }

  // Set schedule for a fixture (match)
  static Future<bool> setMatchSchedule(int fixtureId, String matchTime) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/matches/$fixtureId/schedule'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'match_time': matchTime}),
    );
    return res.statusCode == 200;
  }

  // Set score and advance winner for a match
  static Future<Map<String, dynamic>> setMatchScoreAndAdvance(
    int matchId,
    int scoreA,
    int scoreB,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final res = await http.post(
      Uri.parse('$baseUrl/matches/$matchId/score'),
      headers: {
        if (token != null) 'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'score_a': scoreA, 'score_b': scoreB}),
    );
    if (res.statusCode == 200) {
      return json.decode(res.body);
    } else {
      throw Exception('Failed to update score and advance winner');
    }
  }
}
