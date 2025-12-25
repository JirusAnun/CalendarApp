class BookingContext {
  final String id;
  final String userId;
  final String name;
  final String? description;
  final bool enabled;
  final String visibility;
  final AvailabilityRules availabilityRules;
  final int? minNotice;
  final int? maxBookingsPerDay;
  final int? bufferBefore;
  final int? bufferAfter;
  final DateTime createdAt;
  final DateTime updatedAt;

  BookingContext({
    required this.id,
    required this.userId,
    required this.name,
    this.description,
    required this.enabled,
    required this.visibility,
    required this.availabilityRules,
    this.minNotice,
    this.maxBookingsPerDay,
    this.bufferBefore,
    this.bufferAfter,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookingContext.fromJson(Map<String, dynamic> json) {
    // Handle partial context data (when embedded in events)
    // Some fields may be missing when context is included in event responses
    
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
    
    // Handle availabilityRules - may be missing in partial context
    AvailabilityRules? parseAvailabilityRules(dynamic value) {
      if (value == null || value is! Map<String, dynamic>) {
        // Return default availability rules if missing
        return AvailabilityRules(
          daysOfWeek: [1, 2, 3, 4, 5], // Weekdays
          timeRanges: [
            TimeRange(start: '09:00', end: '17:00'),
          ],
        );
      }
      return AvailabilityRules.fromJson(value);
    }
    
    return BookingContext(
      id: (json['id'] ?? '').toString(),
      userId: (json['userId'] ?? '').toString(), // May be missing in partial context
      name: (json['name'] ?? 'Unknown').toString(),
      description: parseString(json['description']),
      enabled: json['enabled'] as bool? ?? true,
      visibility: (json['visibility'] ?? 'public').toString(),
      availabilityRules: parseAvailabilityRules(json['availabilityRules'])!,
      minNotice: json['minNotice'] as int?,
      maxBookingsPerDay: json['maxBookingsPerDay'] as int?,
      bufferBefore: json['bufferBefore'] as int?,
      bufferAfter: json['bufferAfter'] as int?,
      createdAt: parseDateTime(json['createdAt']),
      updatedAt: parseDateTime(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'name': name,
      'description': description,
      'enabled': enabled,
      'visibility': visibility,
      'availabilityRules': availabilityRules.toJson(),
      'minNotice': minNotice,
      'maxBookingsPerDay': maxBookingsPerDay,
      'bufferBefore': bufferBefore,
      'bufferAfter': bufferAfter,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class AvailabilityRules {
  final List<int> daysOfWeek;
  final List<TimeRange> timeRanges;

  AvailabilityRules({
    required this.daysOfWeek,
    required this.timeRanges,
  });

  factory AvailabilityRules.fromJson(Map<String, dynamic> json) {
    // Handle null or missing fields
    final daysOfWeekList = json['daysOfWeek'];
    final timeRangesList = json['timeRanges'];
    
    return AvailabilityRules(
      daysOfWeek: daysOfWeekList != null && daysOfWeekList is List
          ? (daysOfWeekList as List).map((e) => e as int).toList()
          : [1, 2, 3, 4, 5], // Default to weekdays
      timeRanges: timeRangesList != null && timeRangesList is List
          ? (timeRangesList as List)
              .map((e) => TimeRange.fromJson(e as Map<String, dynamic>))
              .toList()
          : [TimeRange(start: '09:00', end: '17:00')], // Default time range
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'daysOfWeek': daysOfWeek,
      'timeRanges': timeRanges.map((e) => e.toJson()).toList(),
    };
  }
}

class TimeRange {
  final String start;
  final String end;

  TimeRange({required this.start, required this.end});

  factory TimeRange.fromJson(Map<String, dynamic> json) {
    return TimeRange(
      start: (json['start'] ?? '09:00').toString(),
      end: (json['end'] ?? '17:00').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'start': start,
      'end': end,
    };
  }
}

