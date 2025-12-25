import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/api_service.dart';
import 'booking_confirm_screen.dart';

class BookingLandingScreen extends StatefulWidget {
  final String slug;

  const BookingLandingScreen({super.key, required this.slug});

  @override
  State<BookingLandingScreen> createState() => _BookingLandingScreenState();
}

class _BookingLandingScreenState extends State<BookingLandingScreen> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _bookingLink;
  List<Map<String, dynamic>> _contexts = [];
  Map<String, dynamic>? _selectedContext;
  List<Map<String, dynamic>> _availableSlots = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadBookingLink();
    _checkAppInstalled();
  }

  void _checkAppInstalled() {
    // JavaScript to check if app is installed and show "Open in App" button
    // This would be implemented with dart:html or js package
  }

  Future<void> _loadBookingLink() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final bookingLink = await _apiService.getBookingLink(widget.slug);
      
      final contexts = (bookingLink['contexts'] as List)
          .map((e) => e as Map<String, dynamic>)
          .toList();

      setState(() {
        _bookingLink = bookingLink;
        _contexts = contexts;
        if (_contexts.isNotEmpty) {
          _selectedContext = _contexts.first;
          _loadAvailability();
        }
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _loadAvailability() async {
    if (_selectedContext == null || _bookingLink == null) return;

    try {
      final user = _bookingLink!['user'] as Map<String, dynamic>;
      final userId = user['id'] as String;
      final now = DateTime.now();
      final endDate = now.add(const Duration(days: 30));

      final availability = await _apiService.getAvailability(
        userId: userId,
        contextId: _selectedContext!['id'] as String,
        startDate: now.toIso8601String(),
        endDate: endDate.toIso8601String(),
        timezone: user['timezone'] as String? ?? 'UTC',
      );

      setState(() {
        _availableSlots = (availability['slots'] as List)
            .map((e) => e as Map<String, dynamic>)
            .toList();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading availability: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _bookingLink == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_error ?? 'Booking link not found'),
            ],
          ),
        ),
      );
    }

    final user = _bookingLink!['user'] as Map<String, dynamic>;

    return Scaffold(
      appBar: AppBar(
        title: Text(user['name'] ?? 'Booking'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // User profile
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundImage: user['image'] != null
                        ? NetworkImage(user['image'] as String)
                        : null,
                    child: user['image'] == null
                        ? Text((user['name'] as String? ?? 'U')[0])
                        : null,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user['name'] ?? 'User',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Context selector
          const Text(
            'What are you booking?',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<Map<String, dynamic>>(
            value: _selectedContext,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
            items: _contexts.map((context) {
              return DropdownMenuItem(
                value: context,
                child: Text(context['name'] as String),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedContext = value;
                _loadAvailability();
              });
            },
          ),
          const SizedBox(height: 24),
          // Available slots
          const Text(
            'Available Times',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (_availableSlots.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('No available time slots')),
              ),
            )
          else
            ..._availableSlots.map((slot) {
              final start = DateTime.parse(slot['start'] as String);
              final end = DateTime.parse(slot['end'] as String);
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  title: Text(
                    '${start.hour}:${start.minute.toString().padLeft(2, '0')} - ${end.hour}:${end.minute.toString().padLeft(2, '0')}',
                  ),
                  subtitle: Text(
                    '${start.day}/${start.month}/${start.year}',
                  ),
                  trailing: const Icon(Icons.arrow_forward),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => BookingConfirmScreen(
                          slug: widget.slug,
                          contextId: _selectedContext!['id'] as String,
                          startTime: start,
                          endTime: end,
                        ),
                      ),
                    );
                  },
                ),
              );
            }),
        ],
      ),
    );
  }
}

