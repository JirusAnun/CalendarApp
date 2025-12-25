import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/calendar/calendar_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, authService, _) {
        // Debug logging
        debugPrint('App rebuild - isLoading: ${authService.isLoading}, isAuthenticated: ${authService.isAuthenticated}, onboardingCompleted: ${authService.user?.onboardingCompleted}');
        
        if (authService.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!authService.isAuthenticated) {
          return const LoginScreen();
        }

        if (authService.user?.onboardingCompleted != true) {
          return const OnboardingScreen();
        }

        // Calendar is now the default landing page
        return const DashboardScreen();
      },
    );
  }
}

