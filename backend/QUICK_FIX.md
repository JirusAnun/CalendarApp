# Quick Fix for "Unauthorized" Error

## Your credentials are set! ✅
Your Google OAuth credentials are configured correctly.

## Most Common Issue: Not Authenticated

The "Unauthorized" error means you're trying to access a protected endpoint without being logged in.

### Solution 1: Authenticate First (Web)

1. **Restart your server** (if you just updated .env):
   ```bash
   # Stop server (Ctrl+C), then:
   npm run dev
   ```

2. **Sign in via browser:**
   - Open: `http://localhost:3000/api/auth/signin/google`
   - Sign in with your Google account
   - You'll be redirected back

3. **Now test the endpoint:**
   ```bash
   # Check your session:
   curl http://localhost:3000/api/auth/session
   
   # Or in browser, go to:
   http://localhost:3000/api/users
   ```

### Solution 2: Use Mobile App Authentication

If you're using the mobile app:
1. Make sure Google Sign-In is configured (see `mobile/GOOGLE_SIGNIN_SETUP.md`)
2. Tap "Sign in with Google" in the app
3. The app will get a JWT token automatically

### Solution 3: Use Public Endpoints (No Auth Required)

These endpoints don't require authentication:
- `GET /api/health` - Health check
- `GET /api/booking-links/[slug]` - Get public booking link
- `POST /api/booking-links/[slug]/book` - Book event
- `GET /api/availability?userId=...` - Get availability (public)

### Solution 4: Get JWT Token for API Calls

If you need to make API calls programmatically:

1. **Sign in via web first:**
   ```bash
   # Open in browser:
   http://localhost:3000/api/auth/signin/google
   ```

2. **Get JWT token:**
   ```bash
   # After signing in, get token:
   curl -X POST http://localhost:3000/api/auth/token \
     -H "Cookie: next-auth.session-token=YOUR_SESSION_COOKIE"
   ```

3. **Use token in API calls:**
   ```bash
   curl -H "Authorization: Bearer YOUR_TOKEN" \
     http://localhost:3000/api/users
   ```

## Which Endpoint Are You Trying to Access?

**If it's `/api/users`:**
- ✅ Requires authentication
- Sign in first, then access

**If it's `/api/contexts`:**
- ✅ Requires authentication
- Sign in first, then access

**If it's `/api/booking-links/[slug]`:**
- ❌ Public endpoint
- Should work without auth
- If you get "Unauthorized", check the endpoint URL

## Still Not Working?

1. **Check server logs** - Look for error messages
2. **Verify server is running** - `npm run dev` should show "Ready"
3. **Check database connection** - `curl http://localhost:3000/api/health`
4. **Restart server** - Sometimes needed after .env changes

## Quick Test

Run this to verify everything works:

```bash
# 1. Health check (should work)
curl http://localhost:3000/api/health

# 2. Try to get session (will fail if not logged in - this is normal)
curl http://localhost:3000/api/auth/session

# 3. Sign in via browser:
# Open: http://localhost:3000/api/auth/signin/google

# 4. After signing in, try again:
curl http://localhost:3000/api/auth/session
# Should return your session data
```

