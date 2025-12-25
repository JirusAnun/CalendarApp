# Authentication Troubleshooting Guide

## Common Issues and Solutions

### 1. "Unauthorized" Error

**Possible Causes:**

#### A. Trying to access protected endpoint without authentication
- **Solution**: You need to authenticate first
  - **Web**: Visit `http://localhost:3000/api/auth/signin/google`
  - **Mobile**: Use the Google Sign-In button in the app
  - **API**: Include JWT token in Authorization header: `Bearer <token>`

#### B. Server not restarted after updating .env
- **Solution**: Restart your Next.js server
  ```bash
  # Stop the server (Ctrl+C)
  # Then restart:
  npm run dev
  ```

#### C. Google OAuth credentials are placeholders
- **Current status**: Your `.env` has:
  ```
  GOOGLE_CLIENT_ID="your-google-client-id"
  GOOGLE_CLIENT_SECRET="your-google-client-secret"
  ```
- **Solution**: Replace with real credentials from Google Cloud Console

### 2. How to Get Google OAuth Credentials

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing one
3. Enable Google+ API:
   - Go to "APIs & Services" > "Library"
   - Search for "Google+ API" and enable it
4. Create OAuth 2.0 Client ID:
   - Go to "APIs & Services" > "Credentials"
   - Click "Create Credentials" > "OAuth 2.0 Client ID"
   - Application type: **Web application**
   - Authorized redirect URIs:
     - `http://localhost:3000/api/auth/callback/google`
   - Click "Create"
5. Copy the Client ID and Client Secret
6. Update your `.env` file:
   ```
   GOOGLE_CLIENT_ID="123456789-abc.apps.googleusercontent.com"
   GOOGLE_CLIENT_SECRET="GOCSPX-xxxxxxxxxxxxx"
   ```
7. Restart the server

### 3. Testing Authentication

#### Test Web Authentication:
```bash
# 1. Start server
npm run dev

# 2. Open browser to:
http://localhost:3000/api/auth/signin/google

# 3. Sign in with Google

# 4. Check session:
curl http://localhost:3000/api/auth/session
```

#### Test Mobile Authentication:
1. Make sure you've set up Google Sign-In (see `mobile/GOOGLE_SIGNIN_SETUP.md`)
2. Run the app: `flutter run`
3. Tap "Sign in with Google"
4. Select your Google account

#### Test API with Token:
```bash
# 1. Get token (after signing in via web or mobile)
# Token is returned from /api/auth/token or /api/auth/mobile

# 2. Use token in API calls:
curl -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  http://localhost:3000/api/users
```

### 4. Which Endpoints Require Authentication?

**Public (No auth required):**
- `GET /api/booking-links/[slug]` - Get public booking link
- `POST /api/booking-links/[slug]/book` - Book event (public)
- `GET /api/availability` - Get availability (public)
- `GET /api/health` - Health check

**Protected (Auth required):**
- `GET /api/users` - Get current user
- `PUT /api/users` - Update user
- `GET /api/contexts` - List contexts
- `POST /api/contexts` - Create context
- `GET /api/events` - List events
- `POST /api/events` - Create event
- `GET /api/booking-links` - List booking links
- `POST /api/booking-links` - Create booking link
- `POST /api/ai/context` - Generate context suggestion

### 5. Quick Debug Steps

1. **Check if server is reading .env:**
   ```bash
   # Add this temporarily to see if env vars are loaded
   # In any API route, add:
   console.log('GOOGLE_CLIENT_ID:', process.env.GOOGLE_CLIENT_ID);
   ```

2. **Check database connection:**
   ```bash
   curl http://localhost:3000/api/health
   ```

3. **Check if you have a session:**
   ```bash
   curl http://localhost:3000/api/auth/session
   ```

4. **Verify .env file location:**
   - Should be in `backend/.env` (for Prisma)
   - Should be in `backend/.env.local` (for Next.js, takes precedence)

### 6. Common Mistakes

- ❌ Forgetting to restart server after updating .env
- ❌ Using wrong redirect URI in Google Cloud Console
- ❌ Not including "Bearer " prefix in Authorization header
- ❌ Using placeholder credentials instead of real ones
- ❌ Trying to access protected endpoint without authentication

### 7. Still Having Issues?

1. Check server logs for error messages
2. Verify Google OAuth credentials are correct
3. Make sure database is running and connected
4. Check that NEXTAUTH_SECRET is set
5. Verify NEXTAUTH_URL matches your server URL

