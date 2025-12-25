# Calendar App - Context-Based Booking Platform

A mobile-first personal scheduling and booking platform with context-based availability. Built with Flutter (mobile), Flutter Web (public booking pages), and Next.js API backend.

## Architecture

- **Mobile App**: Flutter (iOS & Android) - Primary user interface
- **Web Booking Pages**: Flutter Web - Public booking pages for people without the app
- **Backend API**: Next.js with TypeScript, Prisma ORM, PostgreSQL
- **Deep Linking**: Universal Links (iOS) + App Links (Android)

## Features

- Context-based availability (Family, Work, Friends, Study, etc.)
- Dynamic availability calculation based on context rules
- Public booking pages with real-time slot availability
- Deep linking - app users redirected to in-app booking pages
- AI-powered context creation suggestions
- Calendar views with event management
- Booking link management and sharing

## Project Structure

```
CalendarApp/
├── backend/          # Next.js API Backend
├── mobile/          # Flutter Mobile App
└── web/              # Flutter Web (Public Booking Pages)
```

## Setup Instructions

### Backend Setup

1. Navigate to `backend/` directory
2. Install dependencies: `npm install`
3. Set up PostgreSQL database (see [PostgreSQL Setup](#postgresql-setup) below)
4. Copy `.env.local.example` to `.env.local` and fill in values
5. Run Prisma migrations: `npm run db:migrate`
6. Start development server: `npm run dev`

#### PostgreSQL Setup

You have several options for setting up PostgreSQL:

**Option 1: Local PostgreSQL Installation**

**macOS (using Homebrew):**
```bash
# Install PostgreSQL
brew install postgresql@14

# Start PostgreSQL service
brew services start postgresql@14

# Create database
createdb calendarapp

# Or using psql
psql postgres
CREATE DATABASE calendarapp;
\q
```

**macOS (using Postgres.app):**
1. Download [Postgres.app](https://postgresapp.com/)
2. Install and launch the app
3. Click "Initialize" to create a new server
4. Open Terminal and run: `createdb calendarapp`

**Linux (Ubuntu/Debian):**
```bash
# Install PostgreSQL
sudo apt update
sudo apt install postgresql postgresql-contrib

# Start PostgreSQL service
sudo systemctl start postgresql
sudo systemctl enable postgresql

# Create database
sudo -u postgres psql
CREATE DATABASE calendarapp;
CREATE USER your_username WITH PASSWORD 'your_password';
GRANT ALL PRIVILEGES ON DATABASE calendarapp TO your_username;
\q
```

**Windows:**
1. Download PostgreSQL from [postgresql.org](https://www.postgresql.org/download/windows/)
2. Run the installer and follow the setup wizard
3. During installation, set a password for the `postgres` user
4. Open pgAdmin or psql and create the database:
   ```sql
   CREATE DATABASE calendarapp;
   ```

**Option 2: Docker (Recommended for Development)**
```bash
# Run PostgreSQL in Docker
docker run --name calendarapp-db \
  -e POSTGRES_PASSWORD=yourpassword \
  -e POSTGRES_DB=calendarapp \
  -p 5432:5432 \
  -d postgres:14

# Your DATABASE_URL will be:
# postgresql://postgres:yourpassword@localhost:5432/calendarapp
```

**Option 3: Cloud Database (Recommended for Production)**

**Supabase (Free tier available):**
1. Sign up at [supabase.com](https://supabase.com)
2. Create a new project
3. Go to Settings > Database
4. Copy the connection string (Connection Pooling or Direct Connection)

**Neon (Free tier available):**
1. Sign up at [neon.tech](https://neon.tech)
2. Create a new project
3. Copy the connection string from the dashboard

**Railway:**
1. Sign up at [railway.app](https://railway.app)
2. Create a new PostgreSQL service
3. Copy the connection string from the service settings

**After setting up PostgreSQL:**
- Update your `.env.local` file with the `DATABASE_URL`:
  ```
  DATABASE_URL="postgresql://username:password@localhost:5432/calendarapp"
  ```
- For cloud databases, use the connection string provided by the service

### Mobile App Setup

1. Navigate to `mobile/` directory
2. Install Flutter dependencies: `flutter pub get`
3. Configure deep linking (see Deep Linking section)
4. Run on device/emulator: `flutter run`

**Note on Authentication:**
- The mobile app currently has a placeholder for Google OAuth
- To implement full OAuth, add `google_sign_in` package (already in pubspec.yaml)
- Or use the web-based OAuth flow by opening: `http://your-api-url/api/auth/signin/google`
- After OAuth, call `/api/auth/mobile` endpoint with user info to get JWT token

### Web Booking Pages Setup

1. Navigate to `web/` directory
2. Install Flutter dependencies: `flutter pub get`
3. Build for web: `flutter build web`
4. Deploy to hosting service

## Environment Variables

### Backend (.env.local)

```
DATABASE_URL=postgresql://user:password@localhost:5432/calendarapp
NEXTAUTH_URL=http://localhost:3000
NEXTAUTH_SECRET=your-secret-key
GOOGLE_CLIENT_ID=your-google-client-id
GOOGLE_CLIENT_SECRET=your-google-client-secret
OPENAI_API_KEY=your-openai-api-key
API_BASE_URL=http://localhost:3000
```

## Authentication Setup

### Backend Authentication

The backend uses NextAuth.js with Google OAuth:
- Users are automatically created in the database on first sign-in
- JWT tokens are generated for mobile app authentication
- Session management for web

**Endpoints:**
- `GET /api/auth/signin/google` - Google OAuth sign-in (web)
- `GET /api/auth/session` - Get current session
- `POST /api/auth/token` - Get JWT token (requires session)
- `POST /api/auth/mobile` - Mobile app authentication (creates user and returns JWT)

### Mobile Authentication

**Option 1: Web-based OAuth (Easier)**
1. Open browser/webview to: `http://your-api-url/api/auth/signin/google`
2. User signs in with Google
3. Redirect back to app with token
4. Store token in secure storage

**Option 2: Native Google Sign-In (Recommended)**
1. Install `google_sign_in` package (already in pubspec.yaml)
2. Implement Google Sign-In in Flutter
3. Send user info to `/api/auth/mobile` endpoint
4. Receive and store JWT token

## Deep Linking Configuration

### iOS Universal Links

1. Create `apple-app-site-association` file and host at: `https://yourapp.com/.well-known/apple-app-site-association`
2. Configure `Info.plist` in `mobile/ios/Runner/Info.plist`

### Android App Links

1. Create `assetlinks.json` file and host at: `https://yourapp.com/.well-known/assetlinks.json`
2. Configure `AndroidManifest.xml` in `mobile/android/app/src/main/AndroidManifest.xml`

## API Endpoints

- `GET /api/users` - Get current user
- `PUT /api/users` - Update user
- `GET /api/contexts` - List contexts
- `POST /api/contexts` - Create context
- `GET /api/events` - List events
- `POST /api/events` - Create event
- `GET /api/booking-links` - List booking links
- `POST /api/booking-links` - Create booking link
- `GET /api/booking-links/[slug]` - Get public booking link
- `POST /api/booking-links/[slug]/book` - Book event
- `GET /api/availability` - Get available time slots
- `POST /api/ai/context` - Generate context suggestion
- `GET /api/health` - Health check

## Development

### Running Backend
```bash
cd backend
npm run dev
```

### Running Mobile App
```bash
cd mobile
flutter run
```

### Running Web Booking Pages
```bash
cd web
flutter run -d chrome
```

## License

MIT
