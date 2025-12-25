import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:io' show Platform;
import 'api_service.dart';
import 'oauth_callback_server.dart';
import '../models/user.dart';

class AuthService extends ChangeNotifier {
  final ApiService _apiService = ApiService();
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
  );
  final OAuthCallbackServer _callbackServer = OAuthCallbackServer();
  User? _user;
  bool _isLoading = true;
  bool _isAuthenticated = false;

  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;

  AuthService() {
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      
      if (token != null) {
        await _apiService.setToken(token);
        _user = await _apiService.getCurrentUser();
        _isAuthenticated = true;
      }
    } catch (e) {
      // Not authenticated
      _isAuthenticated = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loginWithGoogle() async {
    try {
      _isLoading = true;
      notifyListeners();

      // For macOS desktop, use web-based OAuth flow
      if (Platform.isMacOS) {
        await _loginWithGoogleWeb();
        return;
      }

      // For iOS/Android, use native Google Sign-In
      try {
        // Sign in with Google
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          throw Exception('Google sign in was cancelled');
        }

        // Get authentication details
        final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

        // Send user info to backend to create/update user and get JWT token
        final response = await _apiService.authenticateMobile({
          'email': googleUser.email,
          'name': googleUser.displayName,
          'image': googleUser.photoUrl,
          'googleId': googleUser.id,
        });

        // Store token and update user
        await _apiService.setToken(response['token'] as String);
        _user = User.fromJson(response['user'] as Map<String, dynamic>);
        _isAuthenticated = true;
      } on PlatformException catch (e) {
        // If native sign-in fails, fall back to web
        debugPrint('Native Google Sign-In failed: ${e.message}, falling back to web');
        await _loginWithGoogleWeb();
      }
    } catch (e) {
      _isAuthenticated = false;
      debugPrint('Google login error: $e');
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loginWithGoogleWeb() async {
    // For macOS or as fallback, use web-based OAuth
    const baseUrl = 'http://localhost:3000';
    
    // Start local callback server to receive token
    final serverError = await _callbackServer.startListening();
    if (serverError != null) {
      throw Exception('Failed to start callback server: $serverError');
    }
    
    final callbackPort = _callbackServer.port ?? 8765;
    final callbackUrl = 'http://localhost:$callbackPort/callback';
    
    // First check if user already has a session
    try {
      final session = await _apiService.checkSession();
      if (session != null) {
        // Already signed in, get token automatically
        debugPrint('Found existing session, getting token...');
        final tokenResponse = await _apiService.getTokenFromSession();
        _callbackServer.stop();
        await _apiService.setToken(tokenResponse['token'] as String);
        _user = User.fromJson(tokenResponse['user'] as Map<String, dynamic>);
        _isAuthenticated = true;
        return;
      }
    } catch (e) {
      debugPrint('No existing session: $e');
    }

    // Build sign-in URL with callback
    final signInUrl = '$baseUrl/api/auth/signin/google?callbackUrl=${Uri.encodeComponent('$baseUrl/api/auth/callback?redirect=$callbackUrl')}';
    final uri = Uri.parse(signInUrl);
    
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      
      // Wait for token from callback server (max 60 seconds)
      debugPrint('Opened browser, waiting for callback on port $callbackPort...');
      debugPrint('Callback URL: $callbackUrl');
      debugPrint('Sign-in URL: $signInUrl');
      
      try {
        final tokenAndUser = await _callbackServer.waitForToken(timeout: const Duration(seconds: 60));
        
        if (tokenAndUser != null) {
          final token = tokenAndUser['token'];
          if (token != null && token is String) {
            // Got token and user data from callback!
            debugPrint('Received token and user data from callback, signing in...');
            await _apiService.setToken(token);
            
            // Use user data from callback if available, otherwise fetch from API
            final userData = tokenAndUser['user'];
            if (userData != null && userData is Map<String, dynamic>) {
              _user = User.fromJson(userData);
              debugPrint('User data from callback: ${_user?.email}');
            } else {
              debugPrint('No user data in callback, fetching from API...');
              _user = await _apiService.getCurrentUser();
            }
            
            _isAuthenticated = true;
            _isLoading = false;
            notifyListeners();
            debugPrint('Successfully signed in!');
            return;
          } else {
            debugPrint('ERROR: Token is null or not a String: $token');
          }
        } else {
          // Timeout - show manual option
          _callbackServer.stop();
          throw Exception(
            'Sign-in timeout.\n\n'
            'If you completed sign-in:\n'
            '1. Visit: $baseUrl/token\n'
            '2. Click "Copy Token"\n'
            '3. Use "Enter Token Manually" below\n\n'
            'Or try signing in again.'
          );
        }
      } catch (e) {
        _callbackServer.stop();
        debugPrint('Error during callback wait: $e');
        rethrow;
      }
    } else {
      _callbackServer.stop();
      throw Exception('Could not open browser. Please visit: $signInUrl');
    }
  }

  Future<void> setAuthToken(String token) async {
    await _apiService.setToken(token);
    _user = await _apiService.getCurrentUser();
    _isAuthenticated = true;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> logout() async {
    // Sign out from Google
    await _googleSignIn.signOut();
    
    // Clear local token and user
    await _apiService.setToken(null);
    _user = null;
    _isAuthenticated = false;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      debugPrint('Refreshing user data...');
      _user = await _apiService.getCurrentUser();
      debugPrint('User refreshed: ${_user?.email}, onboardingCompleted: ${_user?.onboardingCompleted}');
      notifyListeners();
      debugPrint('Listeners notified after refresh');
    } catch (e) {
      debugPrint('Error refreshing user: $e');
      rethrow; // Re-throw so caller knows it failed
    }
  }
}

