import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../models/context.dart';
import '../models/event.dart';
import '../models/booking_link.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:3000/api';
  String? _token;

  Future<String?> getToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
    return _token;
  }

  Future<void> setToken(String? token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    if (token != null) {
      await prefs.setString('auth_token', token);
      print('Token stored successfully (length: ${token.length})');
    } else {
      await prefs.remove('auth_token');
      print('Token removed');
    }
  }

  Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    if (token == null) {
      print('WARNING: No token available for API request');
    } else {
      print('Token available for API request (length: ${token.length})');
    }
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<T> _handleResponse<T>(
    http.Response response,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = json.decode(response.body) as Map<String, dynamic>;
      return fromJson(data);
    } else {
      final error = json.decode(response.body);
      throw Exception(error['error'] ?? 'Request failed');
    }
  }

  // User endpoints
  Future<User> getCurrentUser() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/users'),
        headers: headers,
      );
      print('Get current user response status: ${response.statusCode}');
      print('Get current user response body: ${response.body}');
      return _handleResponse(response, (json) => User.fromJson(json));
    } catch (e) {
      print('Error in getCurrentUser: $e');
      rethrow;
    }
  }

  Future<User> updateUser(Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      print('Updating user with data: $data');
      final response = await http.put(
        Uri.parse('$baseUrl/users'),
        headers: headers,
        body: json.encode(data),
      );
      print('Update user response status: ${response.statusCode}');
      print('Update user response body: ${response.body}');
      return _handleResponse(response, (json) => User.fromJson(json));
    } catch (e) {
      print('Error in updateUser: $e');
      rethrow;
    }
  }

  // Context endpoints
  Future<List<BookingContext>> getContexts() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/contexts'),
      headers: headers,
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = json.decode(response.body) as List;
      return data.map((e) => BookingContext.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to fetch contexts');
  }

  Future<BookingContext> createContext(Map<String, dynamic> data) async {
    try {
      final headers = await _getHeaders();
      final token = await getToken();
      print('Creating context - token present: ${token != null}, token length: ${token?.length ?? 0}');
      print('Request URL: $baseUrl/contexts');
      print('Request headers: ${headers.keys.toList()}');
      
      final response = await http.post(
        Uri.parse('$baseUrl/contexts'),
        headers: headers,
        body: json.encode(data),
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      return _handleResponse(response, (json) => BookingContext.fromJson(json));
    } catch (e) {
      print('Error in createContext: $e');
      print('Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  Future<BookingContext> updateContext(String id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/contexts/$id'),
      headers: headers,
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => BookingContext.fromJson(json));
  }

  Future<void> deleteContext(String id) async {
    try {
      final headers = await _getHeaders();
      debugPrint('Deleting context: $id');
      debugPrint('Request headers: ${headers.keys.toList()}');
      final response = await http.delete(
        Uri.parse('$baseUrl/contexts/$id'),
        headers: headers,
      );
      debugPrint('Delete context response status: ${response.statusCode}');
      debugPrint('Delete context response body: ${response.body}');
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final result = json.decode(response.body) as Map<String, dynamic>;
        // Check if it was actually deleted or just disabled
        if (result['disabled'] == true) {
          debugPrint('Context was disabled (has active events), not deleted');
          // This is okay - context is disabled, not deleted
          return;
        }
        debugPrint('Context successfully deleted');
        return;
      } else {
        final error = json.decode(response.body) as Map<String, dynamic>;
        throw Exception(error['error'] ?? 'Failed to delete context');
      }
    } catch (e) {
      debugPrint('Error deleting context: $e');
      rethrow;
    }
  }

  // Event endpoints
  Future<List<Event>> getEvents({
    String? startDate,
    String? endDate,
    String? contextId,
  }) async {
    try {
      final headers = await _getHeaders();
      final token = await getToken();
      print('Fetching events - token present: ${token != null}, token length: ${token?.length ?? 0}');
      final uri = Uri.parse('$baseUrl/events').replace(queryParameters: {
        if (startDate != null) 'startDate': startDate,
        if (endDate != null) 'endDate': endDate,
        if (contextId != null) 'contextId': contextId,
      });
      print('Events request URL: $uri');
      print('Events request headers: ${headers.keys.toList()}');
      final response = await http.get(uri, headers: headers);
      print('Events response status: ${response.statusCode}');
      print('Events response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
      
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = json.decode(response.body) as List;
        print('Parsed ${data.length} events');
        final events = <Event>[];
        for (int i = 0; i < data.length; i++) {
          final eventData = data[i] as Map<String, dynamic>;
          try {
            print('Parsing event $i: ${eventData['id']}');
            final event = Event.fromJson(eventData);
            events.add(event);
            print('Successfully parsed event $i');
          } catch (e, stackTrace) {
            print('Error parsing event $i: $e');
            print('Event data: $eventData');
            print('Stack trace: $stackTrace');
            rethrow;
          }
        }
        return events;
      } else {
        final error = json.decode(response.body);
        throw Exception(error['error'] ?? 'Failed to fetch events');
      }
    } catch (e) {
      print('Error in getEvents: $e');
      print('Error type: ${e.runtimeType}');
      rethrow;
    }
  }

  Future<Event> createEvent(Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/events'),
      headers: headers,
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => Event.fromJson(json));
  }

  Future<Event> updateEvent(String id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/events/$id'),
      headers: headers,
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => Event.fromJson(json));
  }

  Future<void> deleteEvent(String id) async {
    final headers = await _getHeaders();
    final response = await http.delete(
      Uri.parse('$baseUrl/events/$id'),
      headers: headers,
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to delete event');
    }
  }

  // Booking link endpoints
  Future<List<BookingLink>> getBookingLinks() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/booking-links'),
      headers: headers,
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = json.decode(response.body) as List;
      return data.map((e) => BookingLink.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to fetch booking links');
  }

  Future<BookingLink> createBookingLink(Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/booking-links'),
      headers: headers,
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => BookingLink.fromJson(json));
  }

  Future<BookingLink> updateBookingLink(String id, Map<String, dynamic> data) async {
    final headers = await _getHeaders();
    final response = await http.put(
      Uri.parse('$baseUrl/booking-links/update/$id'),
      headers: headers,
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => BookingLink.fromJson(json));
  }

  // Sync booking link with all enabled, public contexts
  Future<void> syncBookingLinkWithContexts() async {
    try {
      // Get all enabled, public contexts
      final contexts = await getContexts();
      final enabledPublicContexts = contexts
          .where((c) => c.enabled && c.visibility == 'public')
          .map((c) => c.id)
          .toList();

      if (enabledPublicContexts.isEmpty) {
        debugPrint('No enabled public contexts to sync');
        return;
      }

      // Get existing booking links
      final bookingLinks = await getBookingLinks();
      
      if (bookingLinks.isEmpty) {
        // Create new booking link if none exists
        await createBookingLink({'contexts': enabledPublicContexts});
        debugPrint('Created new booking link with ${enabledPublicContexts.length} contexts');
      } else {
        // Update the first (default) booking link
        final defaultLink = bookingLinks.first;
        await updateBookingLink(defaultLink.id, {'contexts': enabledPublicContexts});
        debugPrint('Updated booking link with ${enabledPublicContexts.length} contexts');
      }
    } catch (e) {
      debugPrint('Error syncing booking link: $e');
      rethrow;
    }
  }

  // Availability endpoint
  Future<Map<String, dynamic>> getAvailability({
    required String userId,
    String? contextId,
    required String startDate,
    required String endDate,
    required String timezone,
    int duration = 60,
  }) async {
    final headers = await _getHeaders();
    final uri = Uri.parse('$baseUrl/availability').replace(queryParameters: {
      'userId': userId,
      if (contextId != null) 'contextId': contextId,
      'startDate': startDate,
      'endDate': endDate,
      'timezone': timezone,
      'duration': duration.toString(),
    });
    final response = await http.get(uri, headers: headers);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to fetch availability');
  }

  // AI endpoint
  Future<Map<String, dynamic>> generateContextSuggestion(String description) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/ai/context'),
      headers: headers,
      body: json.encode({'description': description}),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to generate context suggestion');
  }

  // Public booking endpoints
  Future<Map<String, dynamic>> getBookingLink(String slug) async {
    final response = await http.get(Uri.parse('$baseUrl/booking-links/$slug'));
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    }
    throw Exception('Failed to fetch booking link');
  }

  Future<Event> bookEvent(String slug, Map<String, dynamic> data) async {
    final response = await http.post(
      Uri.parse('$baseUrl/booking-links/$slug/book'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(data),
    );
    return _handleResponse(response, (json) => Event.fromJson(json));
  }

  // Mobile authentication endpoint
  Future<Map<String, dynamic>> authenticateMobile(Map<String, dynamic> userInfo) async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/mobile'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(userInfo),
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else {
      final error = json.decode(response.body);
      throw Exception(error['error'] ?? 'Authentication failed');
    }
  }

  // Get token from existing web session
  Future<Map<String, dynamic>> getTokenFromSession() async {
    final response = await http.post(
      Uri.parse('$baseUrl/auth/token'),
      headers: {'Content-Type': 'application/json'},
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json.decode(response.body) as Map<String, dynamic>;
    } else {
      final error = json.decode(response.body);
      throw Exception(error['error'] ?? 'No active session');
    }
  }

  // Check if session exists
  Future<Map<String, dynamic>?> checkSession() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/auth/session'));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      // No session
    }
    return null;
  }

  // Get pending events (bookings awaiting approval)
  Future<List<Event>> getPendingEvents() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('$baseUrl/events?status=pending'),
      headers: headers,
    );
    if (response.statusCode >= 200 && response.statusCode < 300) {
      final data = json.decode(response.body) as List;
      return data.map((e) => Event.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to fetch pending events');
  }

  // Approve or reject a pending event
  Future<Event> approveEvent(String eventId, {required bool approve}) async {
    final headers = await _getHeaders();
    final response = await http.post(
      Uri.parse('$baseUrl/events/$eventId/approve'),
      headers: headers,
      body: json.encode({'action': approve ? 'approve' : 'reject'}),
    );
    return _handleResponse(response, (json) => Event.fromJson(json));
  }
}

