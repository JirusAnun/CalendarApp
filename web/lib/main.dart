import 'package:flutter/material.dart';
import 'screens/booking/booking_landing_screen.dart';

void main() {
  runApp(const BookingWebApp());
}

class BookingWebApp extends StatelessWidget {
  const BookingWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Book a Time',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const BookingWebHome(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class BookingWebHome extends StatelessWidget {
  const BookingWebHome({super.key});

  @override
  Widget build(BuildContext context) {
    // Extract slug from URL
    final uri = Uri.base;
    final pathSegments = uri.pathSegments;
    
    if (pathSegments.length >= 2 && pathSegments[0] == 'book') {
      final slug = pathSegments[1];
      return BookingLandingScreen(slug: slug);
    }

    return const Scaffold(
      body: Center(
        child: Text('Invalid booking link'),
      ),
    );
  }
}

