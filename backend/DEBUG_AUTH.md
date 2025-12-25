# Debug Authentication Issues

## Step 1: Test Environment Variables

Visit this URL to check if env vars are loaded:
```
http://localhost:3000/api/auth/test
```

Expected response:
```json
{
  "hasGoogleClientId": true,
  "hasGoogleClientSecret": true,
  "hasNextAuthSecret": true,
  "hasNextAuthUrl": true,
  "googleClientIdPrefix": "375896835859-k0l96",
  "nextAuthUrl": "http://localhost:3000"
}
```

If any are `false`, the server isn't reading `.env.local` correctly.

## Step 2: Check Google OAuth Redirect URI

**CRITICAL**: The redirect URI in Google Cloud Console must match exactly:

1. Go to [Google Cloud Console](https://console.cloud.google.com/apis/credentials)
2. Click on your OAuth 2.0 Client ID
3. Check "Authorized redirect URIs"
4. Must include: `http://localhost:3000/api/auth/callback/google`
5. Save if you added it

## Step 3: Test Sign-In Flow

1. **Open in browser:**
   ```
   http://localhost:3000/api/auth/signin/google
   ```

2. **What should happen:**
   - Redirects to Google sign-in page
   - You sign in with Google
   - Redirects back to your app
   - Creates session

3. **If you get an error:**
   - Check browser console (F12)
   - Check server logs
   - Common error: "redirect_uri_mismatch" = redirect URI not configured in Google Console

## Step 4: Check Server Logs

Look for errors like:
- "Invalid client" = Wrong Client ID or Secret
- "redirect_uri_mismatch" = Redirect URI not configured
- "Environment variable not found" = .env.local not loaded

## Step 5: Verify Database Connection

```bash
curl http://localhost:3000/api/health
```

Should return:
```json
{
  "status": "ok",
  "database": "connected"
}
```

## Step 6: Test Session After Sign-In

After signing in via browser:

```bash
curl http://localhost:3000/api/auth/session
```

Should return your session data, not `{"error":"Unauthorized"}`

## Common Issues

### Issue 1: "redirect_uri_mismatch"
**Solution**: Add `http://localhost:3000/api/auth/callback/google` to Google Cloud Console

### Issue 2: Server not reading .env.local
**Solution**: 
1. Make sure file is named exactly `.env.local` (not `.env.local.txt`)
2. Restart server completely
3. Check file is in `backend/` directory

### Issue 3: "Invalid client"
**Solution**: 
1. Verify Client ID and Secret are correct
2. Make sure you're using the "Web application" client, not iOS/Android
3. Check for extra spaces or quotes in .env.local

### Issue 4: Still getting "Unauthorized" after sign-in
**Solution**:
1. Clear browser cookies for localhost:3000
2. Try incognito/private window
3. Check if session is being created: `curl http://localhost:3000/api/auth/session`

## Quick Test Script

Run these commands in order:

```bash
# 1. Check env vars
curl http://localhost:3000/api/auth/test

# 2. Check health
curl http://localhost:3000/api/health

# 3. Try to get session (will fail if not logged in - this is normal)
curl http://localhost:3000/api/auth/session

# 4. Sign in via browser:
# Open: http://localhost:3000/api/auth/signin/google

# 5. After signing in, check session again:
curl http://localhost:3000/api/auth/session
```

## Still Not Working?

Please provide:
1. The exact error message you're seeing
2. Which endpoint you're trying to access
3. Whether you've signed in via browser
4. Output from: `curl http://localhost:3000/api/auth/test`

