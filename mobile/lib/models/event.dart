import 'context.dart';

class Event {
  final String id;
  final String userId;
  final String contextId;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final String? notes;
  final String? bookerEmail;
  final String? bookerName;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final BookingContext? context;

  Event({
    required this.id,
    required this.userId,
    required this.contextId,
    required this.title,
    required this.startTime,
    required this.endTime,
    this.notes,
    this.bookerEmail,
    this.bookerName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.context,
  });

  factory Event.fromJson(Map<String, dynamic> json) {
    // Handle nullable fields safely
    String? parseString(dynamic value) {
      if (value == null) return null;
      return value.toString();
    }
    
    DateTime parseDateTime(dynamic value) {
      if (value == null) return DateTime.now();
      if (value is String) {
        return DateTime.parse(value);
      }
      if (value is DateTime) {
        return value;
      }
      return DateTime.now();
    }
    
    return Event(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(),
      contextId: (json['contextId'] ?? '').toString(),
      title: (json['title'] ?? 'Untitled Event').toString(),
      startTime: parseDateTime(json['startTime']),
      endTime: parseDateTime(json['endTime']),
      notes: parseString(json['notes']),
      bookerEmail: parseString(json['bookerEmail']),
      bookerName: parseString(json['bookerName']),
      status: (json['status'] ?? 'confirmed').toString(),
      createdAt: parseDateTime(json['createdAt']),
      updatedAt: parseDateTime(json['updatedAt']),
      context: json['context'] != null && json['context'] is Map<String, dynamic>
          ? _parseContextSafely(json['context'] as Map<String, dynamic>)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'contextId': contextId,
      'title': title,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'notes': notes,
      'bookerEmail': bookerEmail,
      'bookerName': bookerName,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
  
  // Helper to safely parse context when embedded in event (may be partial)
  static BookingContext? _parseContextSafely(Map<String, dynamic> contextJson) {
    try {
      return BookingContext.fromJson(contextJson);
    } catch (e) {
      print('Warning: Failed to parse context from event: $e');
      print('Context data: $contextJson');
      // Return null if context parsing fails - event can still be used without context
      return null;
    }
  }
}

