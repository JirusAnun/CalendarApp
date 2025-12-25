import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';

  Future<Map<String, dynamic>> getBookingLink(String slug) async {
    final response = await http.get(Uri.parse('$baseUrl/booking-links/$slug'));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to fetch booking link');
  }

  Future<Map<String, dynamic>> getAvailability({
    required String userId,
    String? contextId,
    required String startDate,
    required String endDate,
    required String timezone,
    int duration = 60,
  }) async {
    final uri = Uri.parse('$baseUrl/availability').replace(queryParameters: {
      'userId': userId,
      if (contextId != null) 'contextId': contextId,
      'startDate': startDate,
      'endDate': endDate,
      'timezone': timezone,
      'duration': duration.toString(),
    });
    final response = await http.get(uri);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to fetch availability');
  }

  Future<Map<String, dynamic>> bookEvent(String slug, Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/booking-links/$slug/book'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(data),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    final error = json.decode(response.body);
    throw Exception(error['error'] ?? 'Failed to book event');
  }
}

