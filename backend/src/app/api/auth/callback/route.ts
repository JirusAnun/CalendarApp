import { NextRequest, NextResponse } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { prisma } from '@/lib/db';
import jwt from 'jsonwebtoken';

/**
 * Callback endpoint after OAuth sign-in
 * Returns token in a format that can be used by the mobile app
 */
export async function GET(request: NextRequest) {
  try {
    const session = await getServerSession(authOptions);
    
    if (!session || !session.user) {
      // Redirect to sign-in if not authenticated
      return NextResponse.redirect(new URL('/api/auth/signin/google', request.url));
    }

    // Get user from database
    const user = await prisma.user.findUnique({
      where: { id: session.user.id },
    });

    if (!user) {
      return NextResponse.json({ error: 'User not found' }, { status: 404 });
    }

    // Generate JWT token
    const token = jwt.sign(
      { 
        id: user.id,
        email: user.email,
        name: user.name,
      },
      process.env.NEXTAUTH_SECRET!,
      { expiresIn: '30d' }
    );

    // Check for redirect URL (from mobile app callback server)
    const { searchParams } = new URL(request.url);
    const redirectUrl = searchParams.get('redirect');

    console.log('Callback endpoint - redirectUrl:', redirectUrl);
    console.log('Callback endpoint - has session:', !!session);

    // If redirect URL is provided (from mobile app), redirect with token and user data
    if (redirectUrl) {
      try {
        const redirectUri = new URL(redirectUrl);
        redirectUri.searchParams.set('token', token);
        // Include full user data as JSON in query param
        const userData = {
          id: user.id,
          email: user.email,
          name: user.name,
          image: user.image,
          timezone: user.timezone,
          onboardingCompleted: user.onboardingCompleted,
          createdAt: user.createdAt.toISOString(),
          updatedAt: user.updatedAt.toISOString(),
        };
        redirectUri.searchParams.set('user', JSON.stringify(userData));
        console.log('Redirecting to:', redirectUri.toString());
        return NextResponse.redirect(redirectUri.toString());
      } catch (error) {
        console.error('Error creating redirect URL:', error);
        // Fall through to HTML response
      }
    }

    // Otherwise, return HTML page with token
    const html = `
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <title>Sign In Successful</title>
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
      box-shadow: 0 4px 6px rgba(0,0,0,0.1);
      text-align: center;
      max-width: 400px;
    }
    .success {
      color: #10b981;
      font-size: 48px;
      margin-bottom: 1rem;
    }
    h1 { margin: 0 0 1rem 0; }
    p { color: #666; margin-bottom: 1.5rem; }
    .token-display {
      background: #f9f9f9;
      padding: 1rem;
      border-radius: 8px;
      margin: 1rem 0;
      word-break: break-all;
      font-size: 12px;
      font-family: monospace;
    }
    button {
      background: #4285f4;
      color: white;
      border: none;
      padding: 12px 24px;
      border-radius: 8px;
      cursor: pointer;
      font-size: 16px;
      margin: 0.5rem;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="success">✓</div>
    <h1>Sign In Successful!</h1>
    <p>You can now close this window.</p>
    <p style="font-size: 14px; color: #999;">The app should automatically detect your sign-in.</p>
    <div class="token-display" id="token">${token}</div>
    <button onclick="copyToken()">Copy Token</button>
    <button onclick="openApp()">Open in App</button>
  </div>
  <script>
    const token = '${token}';
    
    function copyToken() {
      navigator.clipboard.writeText(token);
      alert('Token copied!');
    }
    
    function openApp() {
      // Try to open app with deep link
      window.location.href = '${appScheme}://auth?token=' + encodeURIComponent(token);
      
      // Fallback: show token if app doesn't open
      setTimeout(() => {
        alert('If app didn\'t open, copy the token above and paste it in the app.');
      }, 1000);
    }
    
    // Auto-try to open app after a short delay
    setTimeout(() => {
      openApp();
    }, 500);
  </script>
</body>
</html>
    `;

    return new NextResponse(html, {
      headers: { 'Content-Type': 'text/html' },
    });
  } catch (error) {
    console.error('Callback error:', error);
    return NextResponse.json({ error: 'Failed to process callback' }, { status: 500 });
  }
}

