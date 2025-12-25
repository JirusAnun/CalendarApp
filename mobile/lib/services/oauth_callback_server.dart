import 'dart:io';
import 'dart:convert';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

class OAuthCallbackServer {
  HttpServer? _server;
  String? _receivedToken;
  String? _receivedUserData;
  bool _isListening = false;

  Future<String?> startListening({int port = 8765}) async {
    if (_isListening) {
      return _receivedToken;
    }

    _isListening = true;
    _receivedToken = null;

    final handler = Pipeline()
        .addMiddleware(logRequests())
        .addHandler((Request request) async {
      // Log all incoming requests for debugging
      print('Callback server received request: ${request.method} ${request.url}');
      print('Path: ${request.url.path}');
      print('Query params: ${request.url.queryParameters}');
      
      // Handle both '/callback' and 'callback' paths, and root path
      final path = request.url.path;
      final isCallbackPath = path == '/callback' || 
                            path == 'callback' || 
                            path == '/token' || 
                            path == 'token' ||
                            path == '/' ||
                            path.isEmpty;
      
      if (isCallbackPath) {
        final token = request.url.queryParameters['token'];
        final userDataJson = request.url.queryParameters['user'];
        print('Callback received - token: ${token != null ? "present (${token.length} chars)" : "missing"}, user: ${userDataJson != null ? "present" : "missing"}');
        if (token != null) {
          _receivedToken = token;
          _receivedUserData = userDataJson;
          print('Token and user data stored successfully');
          return Response.ok(
            '''
<!DOCTYPE html>
<html>
<head>
  <title>Success</title>
  <style>
    body {
      font-family: system-ui, sans-serif;
      display: flex;
      justify-content: center;
      align-items: center;
      height: 100vh;
      margin: 0;
      background: #f5f5f5;
    }
    .container {
      background: white;
      padding: 2rem;
      border-radius: 12px;
      text-align: center;
    }
    .success {
      color: #10b981;
      font-size: 48px;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="success">✓</div>
    <h1>Sign In Successful!</h1>
    <p>You can close this window.</p>
    <p style="color: #999; font-size: 14px;">The app should sign you in automatically.</p>
  </div>
  <script>
    // Function to close window
    function closeWindow() {
      try {
        window.close();
        // For popups opened by window.open(), this should work
        // For tabs, browsers may prevent closing, so we'll try multiple times
        setTimeout(() => {
          if (!document.hidden) {
            window.close();
          }
        }, 100);
        setTimeout(() => {
          if (!document.hidden) {
            window.close();
          }
        }, 500);
        setTimeout(() => {
          if (!document.hidden) {
            window.close();
          }
        }, 1000);
      } catch (e) {
        console.log('Could not close window:', e);
      }
    }
    
    // Try to close immediately
    closeWindow();
    
    // Also try after page loads
    window.addEventListener('load', () => {
      setTimeout(closeWindow, 100);
    });
  </script>
</body>
</html>
            ''',
            headers: {'Content-Type': 'text/html'},
          );
        } else {
          print('No token in request, returning error page');
          return Response.badRequest(
            body: 'Missing token parameter',
            headers: {'Content-Type': 'text/plain'},
          );
        }
      }
      print('Path not matched, returning 404');
      return Response.notFound('Not found. Path: ${request.url.path}');
    });

    try {
      _server = await shelf_io.serve(
        handler,
        InternetAddress.loopbackIPv4,
        port,
      );
      return null; // Server started successfully
    } catch (e) {
      _isListening = false;
      return 'Failed to start callback server: $e';
    }
  }

  Future<Map<String, dynamic>?> waitForToken({Duration timeout = const Duration(seconds: 60)}) async {
    // Ensure server is listening
    if (!_isListening || _server == null) {
      final error = await startListening();
      if (error != null) {
        print('Error starting server: $error');
        return null;
      }
    }

    print('Waiting for token on port ${_server?.port}...');
    final startTime = DateTime.now();
    
    // Wait for token to be received
    while (_receivedToken == null) {
      await Future.delayed(const Duration(milliseconds: 500));
      final elapsed = DateTime.now().difference(startTime);
      if (elapsed > timeout) {
        print('Timeout waiting for token after ${elapsed.inSeconds} seconds');
        stop();
        return null; // Timeout
      }
    }

    print('Token received!');
    final token = _receivedToken;
    
    // Ensure token is not null
    if (token == null) {
      print('ERROR: Token is null after receiving!');
      stop();
      return null;
    }
    
    Map<String, dynamic>? userData;
    if (_receivedUserData != null) {
      try {
        userData = json.decode(_receivedUserData!) as Map<String, dynamic>;
        print('User data parsed successfully');
      } catch (e) {
        print('Error parsing user data: $e');
      }
    }
    
    final result = <String, dynamic>{'token': token};
    if (userData != null) {
      result['user'] = userData;
    }
    
    stop();
    return result;
  }

  void stop() {
    _server?.close();
    _server = null;
    _isListening = false;
    _receivedToken = null;
    _receivedUserData = null;
  }

  int? get port => _server?.port;
}

