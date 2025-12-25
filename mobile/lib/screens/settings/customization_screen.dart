import 'package:flutter/material.dart';

class CustomizationScreen extends StatelessWidget {
  const CustomizationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customize Booking Page'),
      ),
      body: const Center(
        child: Text('Customization screen - Coming soon'),
      ),
    );
  }
}

