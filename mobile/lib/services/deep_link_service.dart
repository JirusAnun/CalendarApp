import 'package:uni_links/uni_links.dart';
import 'dart:async';

class DeepLinkService {
  StreamSubscription? _linkSubscription;

  void init() {
    _linkSubscription = linkStream.listen((String? link) {
      if (link != null) {
        _handleDeepLink(link);
      }
    }, onError: (err) {
      // Handle error
    });
  }

  void _handleDeepLink(String link) {
    // Parse deep link
    // Format: https://yourapp.com/book/[slug] or yourapp://book/[slug]
    final uri = Uri.parse(link);
    
    if (uri.pathSegments.length >= 2 && uri.pathSegments[0] == 'book') {
      final slug = uri.pathSegments[1];
      // Navigate to booking screen with slug
      // This would be handled by a navigation service or router
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}

