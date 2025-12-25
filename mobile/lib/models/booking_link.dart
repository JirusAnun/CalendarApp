class BookingLink {
  final String id;
  final String userId;
  final String slug;
  final List<String> contexts;
  final DateTime? expiresAt;
  final int? maxBookings;
  final int bookingCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  BookingLink({
    required this.id,
    required this.userId,
    required this.slug,
    required this.contexts,
    this.expiresAt,
    this.maxBookings,
    required this.bookingCount,
    required this.createdAt,
    required this.updatedAt,
  });

  factory BookingLink.fromJson(Map<String, dynamic> json) {
    return BookingLink(
      id: json['id'] as String,
      userId: json['userId'] as String,
      slug: json['slug'] as String,
      contexts: (json['contexts'] as List).map((e) => e as String).toList(),
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null,
      maxBookings: json['maxBookings'] as int?,
      bookingCount: json['bookingCount'] as int? ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'slug': slug,
      'contexts': contexts,
      'expiresAt': expiresAt?.toIso8601String(),
      'maxBookings': maxBookings,
      'bookingCount': bookingCount,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  String get shareUrl => 'https://yourapp.com/book/$slug';
}

