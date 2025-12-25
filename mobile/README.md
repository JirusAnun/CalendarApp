# Mobile App

Flutter mobile app for iOS and Android.

## Setup

1. Install Flutter dependencies: `flutter pub get`
2. Configure API base URL in `lib/services/api_service.dart`
3. Set up deep linking (see main README)
4. Run: `flutter run`

## Features

- Authentication with Google OAuth
- Context management
- Calendar views
- Event management
- Booking link creation and sharing
- Deep link handling for booking pages

## Project Structure

- `lib/models/` - Data models
- `lib/services/` - API and business logic services
- `lib/screens/` - UI screens
- `lib/widgets/` - Reusable widgets

## Deep Linking

The app handles deep links in the format:
- `https://yourapp.com/book/[slug]`
- `yourapp://book/[slug]`

Configure Universal Links (iOS) and App Links (Android) as described in the main README.

