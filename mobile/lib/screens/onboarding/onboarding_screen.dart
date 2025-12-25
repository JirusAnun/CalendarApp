import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../models/context.dart';
import '../../screens/dashboard/dashboard_screen.dart';
import 'dart:io';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 0;
  final PageController _pageController = PageController();
  String? _detectedTimezone;
  List<BookingContext> _contexts = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _detectTimezone();
  }

  void _detectTimezone() {
    // Detect timezone from device
    // In production, use timezone package
    _detectedTimezone = 'UTC'; // Placeholder
  }

  Future<void> _createPresetContexts() async {
    setState(() => _isLoading = true);
    try {
      final apiService = context.read<ApiService>();
      final authService = context.read<AuthService>();
      final userId = authService.user?.id;

      if (userId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error: Not authenticated. Please sign in again.')),
          );
        }
        return;
      }

      final presets = [
        {
          'name': 'Family',
          'description': 'Time for family activities',
          'availabilityRules': {
            'daysOfWeek': [0, 6], // Weekend
            'timeRanges': [
              {'start': '09:00', 'end': '20:00'}
            ],
          },
        },
        {
          'name': 'Friends',
          'description': 'Social time with friends',
          'availabilityRules': {
            'daysOfWeek': [5, 6], // Friday, Saturday
            'timeRanges': [
              {'start': '18:00', 'end': '23:00'}
            ],
          },
        },
        {
          'name': 'Work',
          'description': 'Work-related meetings',
          'availabilityRules': {
            'daysOfWeek': [1, 2, 3, 4, 5], // Weekdays
            'timeRanges': [
              {'start': '09:00', 'end': '17:00'}
            ],
          },
        },
        {
          'name': 'Study',
          'description': 'Study and learning time',
          'availabilityRules': {
            'daysOfWeek': [1, 2, 3, 4, 5, 6],
            'timeRanges': [
              {'start': '19:00', 'end': '22:00'}
            ],
          },
        },
      ];

      _contexts.clear(); // Clear existing contexts
      for (final preset in presets) {
        try {
          final context = await apiService.createContext(preset);
          _contexts.add(context);
        } catch (e) {
          debugPrint('Error creating context ${preset['name']}: $e');
          // Continue with other contexts even if one fails
        }
      }

      if (_contexts.isEmpty) {
        throw Exception('Failed to create any contexts. Please try again.');
      }

      // Auto-create default booking link with all enabled, public contexts
      try {
        // Fetch all contexts again to ensure we have the latest data
        final allContexts = await apiService.getContexts();
        final enabledPublicContextIds = allContexts
            .where((c) => c.enabled && c.visibility == 'public')
            .map((c) => c.id)
            .toList();
        
        if (enabledPublicContextIds.isNotEmpty) {
          await apiService.createBookingLink({
            'contexts': enabledPublicContextIds,
          });
          debugPrint('Default booking link created successfully with ${enabledPublicContextIds.length} contexts');
        } else {
          debugPrint('No enabled public contexts to create booking link');
        }
      } catch (e) {
        debugPrint('Warning: Failed to create default booking link: $e');
        // Don't throw - contexts were created successfully, so we can continue
      }

      // Complete onboarding - try to update user, but don't fail if it doesn't work
      try {
        await apiService.updateUser({'onboardingCompleted': true});
        debugPrint('User onboarding status updated successfully');
      } catch (e) {
        debugPrint('Warning: Failed to update onboarding status: $e');
        // Don't throw - contexts were created successfully, so we can continue
      }
      
      // Refresh user data
      try {
        await authService.refreshUser();
      } catch (e) {
        debugPrint('Warning: Failed to refresh user: $e');
        // Don't throw - this is not critical
      }
      
      if (mounted) {
        setState(() {}); // Update UI to show created contexts
      }
    } catch (e) {
      debugPrint('Error creating preset contexts: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Welcome!'),
        automaticallyImplyLeading: false,
      ),
      body: Stack(
        children: [
          PageView(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentStep = index),
            children: [
              _buildWelcomeStep(),
              _buildTimezoneStep(),
              _buildCompleteStep(), // Removed Contexts step
            ],
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  Widget _buildWelcomeStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.calendar_today, size: 80, color: Colors.blue),
          const SizedBox(height: 32),
          const Text(
            'Welcome to Calendar App!',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Text(
            'Let\'s set up your scheduling preferences',
            style: TextStyle(fontSize: 16, color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTimezoneStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.access_time, size: 80, color: Colors.blue),
          const SizedBox(height: 32),
          const Text(
            'Your Timezone',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            _detectedTimezone ?? 'UTC',
            style: const TextStyle(fontSize: 18),
          ),
          const SizedBox(height: 32),
          const Text(
            'We\'ve detected your timezone. You can change this later in settings.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // _buildContextsStep removed

  Widget _buildCompleteStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle, size: 80, color: Colors.green),
          const SizedBox(height: 32),
          const Text(
            'You\'re All Set!',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          const Text(
            'You can now start creating booking links and managing your schedule.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentStep > 0)
            TextButton(
              onPressed: _isLoading ? null : () {
                if (_pageController.hasClients) {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                }
              },
              child: const Text('Back'),
            )
          else
            const SizedBox(),
          Row(
            children: List.generate(3, (index) { // Reduced to 3 steps
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _currentStep == index ? Colors.blue : Colors.grey,
                ),
              );
            }),
          ),
          if (_currentStep < 2) // Last step index is 2
            ElevatedButton(
              onPressed: _isLoading ? null : () async {
                if (_currentStep == 1) { // Finishing Timezone step
                   await _createPresetContexts();
                }
                
                if (_pageController.hasClients) {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                }
              },
              child: const Text('Next'),
            )
          else
            ElevatedButton(
              onPressed: _isLoading ? null : () async {
                debugPrint('Get Started button pressed');
                setState(() => _isLoading = true);
                
                // Ensure onboarding is marked as complete
                final apiService = context.read<ApiService>();
                final authService = context.read<AuthService>();
                
                try {
                  debugPrint('Current onboarding status: ${authService.user?.onboardingCompleted}');
                  
                  // Always try to update onboarding status to ensure it's set
                  debugPrint('Updating user onboarding status...');
                  await apiService.updateUser({'onboardingCompleted': true});
                  debugPrint('User onboarding status updated successfully');
                  
                  // Refresh user data to trigger navigation
                  debugPrint('Refreshing user data...');
                  await authService.refreshUser();
                  debugPrint('User data refreshed. New status: ${authService.user?.onboardingCompleted}');
                  
                  // Wait a moment for the Consumer to rebuild
                  await Future.delayed(const Duration(milliseconds: 300));
                  
                  // Check if we're still on onboarding screen (Consumer should have navigated)
                  if (mounted) {
                    if (authService.user?.onboardingCompleted == true) {
                      debugPrint('Onboarding completed, navigating to dashboard...');
                      // Manually navigate as fallback if Consumer doesn't rebuild
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const DashboardScreen()),
                      );
                    } else {
                      debugPrint('WARNING: Onboarding status still false after update!');
                      debugPrint('User data: ${authService.user?.toJson()}');
                      // Try one more refresh
                      await authService.refreshUser();
                      await Future.delayed(const Duration(milliseconds: 200));
                      if (mounted && authService.user?.onboardingCompleted == true) {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(builder: (_) => const DashboardScreen()),
                        );
                      }
                    }
                  }
                } catch (e) {
                  debugPrint('Error completing onboarding: $e');
                  
                  // Even if update fails, try to refresh and navigate
                  // The user might have already completed onboarding
                  try {
                    debugPrint('Attempting to refresh user despite error...');
                    await authService.refreshUser();
                    debugPrint('User refreshed after error. Status: ${authService.user?.onboardingCompleted}');
                    
                    if (mounted && authService.user?.onboardingCompleted == true) {
                      debugPrint('Onboarding was already complete, navigating to dashboard...');
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => const DashboardScreen()),
                      );
                    }
                  } catch (refreshError) {
                    debugPrint('Error refreshing user: $refreshError');
                    // Show error
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error: ${refreshError.toString()}'),
                          duration: const Duration(seconds: 3),
                        ),
                      );
                    }
                  }
                } finally {
                  if (mounted) {
                    setState(() => _isLoading = false);
                  }
                }
              },
              child: const Text('Get Started'),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }
}

