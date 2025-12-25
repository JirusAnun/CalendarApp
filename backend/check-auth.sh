#!/bin/bash

echo "=== Authentication Diagnostic ==="
echo ""

echo "1. Checking .env.local file..."
if [ -f .env.local ]; then
  echo "✅ .env.local exists"
  echo "   GOOGLE_CLIENT_ID: $(grep GOOGLE_CLIENT_ID .env.local | cut -d'=' -f2 | cut -c1-30)..."
  echo "   GOOGLE_CLIENT_SECRET: $(grep GOOGLE_CLIENT_SECRET .env.local | cut -d'=' -f2 | cut -c1-15)..."
else
  echo "❌ .env.local does not exist"
fi

echo ""
echo "2. Testing environment variables endpoint..."
echo "   Visit: http://localhost:3000/api/auth/test"
echo "   Or run: curl http://localhost:3000/api/auth/test"

echo ""
echo "3. Testing health endpoint..."
curl -s http://localhost:3000/api/health 2>/dev/null | head -3 || echo "   ❌ Server might not be running"

echo ""
echo "4. Testing session endpoint..."
curl -s http://localhost:3000/api/auth/session 2>/dev/null | head -3 || echo "   ❌ Server might not be running"

echo ""
echo "=== Next Steps ==="
echo "1. Make sure server is running: npm run dev"
echo "2. Visit: http://localhost:3000/api/auth/test (check env vars)"
echo "3. Visit: http://localhost:3000/api/auth/signin/google (sign in)"
echo "4. After signing in, visit: http://localhost:3000/api/auth/session"
echo ""
echo "=== Common Issues ==="
echo "- 'redirect_uri_mismatch': Add http://localhost:3000/api/auth/callback/google to Google Console"
echo "- 'Unauthorized': You need to sign in first at /api/auth/signin/google"
echo "- Server not reading .env.local: Restart server completely"

