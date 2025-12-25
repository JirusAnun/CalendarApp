import { NextRequest } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from './auth';
import jwt from 'jsonwebtoken';
import { prisma } from './db';

export interface AuthenticatedUser {
  id: string;
  email: string;
}

/**
 * Authenticate request from either NextAuth session (web) or JWT token (mobile)
 * Returns the authenticated user or null if not authenticated
 */
export async function authenticateRequest(
  request: NextRequest
): Promise<AuthenticatedUser | null> {
  // First, try NextAuth session (for web requests)
  const session = await getServerSession(authOptions);
  if (session?.user?.id) {
    return {
      id: session.user.id,
      email: session.user.email || '',
    };
  }

  // If no session, try JWT token from Authorization header (for mobile requests)
  const authHeader = request.headers.get('authorization');
  if (authHeader?.startsWith('Bearer ')) {
    const token = authHeader.substring(7);
    try {
      const decoded = jwt.verify(token, process.env.NEXTAUTH_SECRET!) as {
        id: string;
        email: string;
      };
      
      // Verify user still exists in database
      const user = await prisma.user.findUnique({
        where: { id: decoded.id },
        select: { id: true, email: true },
      });
      
      if (user) {
        return {
          id: user.id,
          email: user.email,
        };
      }
    } catch (error) {
      // Invalid token, return null
      console.error('JWT verification error:', error);
    }
  }

  return null;
}

