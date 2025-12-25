# Fix 404 Error on Google Sign-In

## The Problem
When clicking "Sign in with Google" on macOS, the browser opens but shows a 404 error.

## Solution

### Step 1: Restart Your Server
After updating the auth configuration, restart the Next.js server:

```bash
# Stop the server (Ctrl+C)
cd backend
npm run dev
```

### Step 2: Verify Google OAuth Redirect URI

**CRITICAL**: The redirect URI must be configured in Google Cloud Console:

1. Go to [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
2. Click on your OAuth 2.0 Client ID (the one you're using)
3. Under "Authorized redirect URIs", make sure you have:
   ```
   http://localhost:3000/api/auth/callback/google
   ```
4. **Save** the changes

### Step 3: Test the Sign-In URL

Open in your browser:
```
http://localhost:3000/api/auth/signin/google
```

**What should happen:**
1. Redirects to Google sign-in page
2. You sign in with Google
3. Redirects back to: `http://localhost:3000/api/auth/callback/google`
4. Creates session and redirects to home

**If you get 404:**
- Check that the server is running
- Verify the URL is exactly: `http://localhost:3000/api/auth/signin/google`
- Check server logs for errors

### Step 4: Get Your Token After Sign-In

After successfully signing in via browser:

1. **Option A: Use the token endpoint**
   ```bash
   curl -X POST http://localhost:3000/api/auth/token \
     -H "Cookie: $(curl -s -c - http://localhost:3000/api/auth/session | grep -o 'next-auth.session-token=[^;]*')"
   ```
   
   Or visit in browser (after signing in):
   ```
   http://localhost:3000/api/auth/token
   ```

2. **Option B: Check session**
   ```bash
   curl http://localhost:3000/api/auth/session
   ```

### Step 5: Use Token in Mobile App

1. Copy the token from the response
2. In the mobile app, click "Or enter token manually"
3. Paste the token
4. You're signed in!

## Common Issues

### Issue: "redirect_uri_mismatch"
**Solution**: Add `http://localhost:3000/api/auth/callback/google` to Google Cloud Console

### Issue: 404 on `/api/auth/signin/google`
**Solution**: 
- Restart the server
- Check that NextAuth route exists at `src/app/api/auth/[...nextauth]/route.ts`
- Verify NEXTAUTH_URL in .env.local matches your server URL

### Issue: "Invalid client"
**Solution**: 
- Check GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET in .env.local
- Make sure you're using the "Web application" client type
- Restart server after updating .env.local

## Quick Test

```bash
# 1. Check if server is running
curl http://localhost:3000/api/health

# 2. Test NextAuth config
curl http://localhost:3000/api/auth/signin-test

# 3. Try sign-in (will redirect to Google)
# Open in browser: http://localhost:3000/api/auth/signin/google
```

## Alternative: Use Mobile App on iOS/Android

For the best experience, use the mobile app on an actual iOS or Android device where native Google Sign-In works properly.

