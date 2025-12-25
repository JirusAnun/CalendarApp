# Web Booking Pages

Flutter Web application for public booking pages.

## Setup

1. Install Flutter dependencies: `flutter pub get`
2. Configure API base URL in `lib/services/api_service.dart`
3. Build for web: `flutter build web`
4. Deploy to hosting service

## Features

- Public booking landing pages
- Context selection
- Real-time availability display
- Booking confirmation flow
- Universal Link detection (redirects to app if installed)

## Deployment

Build the web app:

```bash
flutter build web
```

Deploy the `build/web` directory to your hosting service.

## Universal Links

The web pages detect if the mobile app is installed and offer to open the booking page in the app via deep links.

