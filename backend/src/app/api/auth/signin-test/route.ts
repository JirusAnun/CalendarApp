import { NextResponse } from 'next/server';

/**
 * Test endpoint to verify NextAuth is working
 */
export async function GET() {
  return NextResponse.json({
    message: 'NextAuth is configured',
    signInUrl: '/api/auth/signin/google',
    instructions: 'Visit /api/auth/signin/google in your browser to sign in',
    note: 'This will redirect to Google OAuth, then back to your app',
  });
}

