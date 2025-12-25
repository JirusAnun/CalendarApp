import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/db';
import jwt from 'jsonwebtoken';
import { z } from 'zod';

const mobileAuthSchema = z.object({
  email: z.string().email(),
  name: z.string().optional(),
  image: z.string().optional(),
  googleId: z.string().optional(),
});

/**
 * Mobile app authentication endpoint
 * Accepts user info from mobile OAuth and creates/updates user, returns JWT token
 */
export async function POST(request: NextRequest) {
  try {
    const body = await request.json();
    const validated = mobileAuthSchema.parse(body);

    // Create or update user in database
    const user = await prisma.user.upsert({
      where: { email: validated.email },
      update: {
        name: validated.name || undefined,
        image: validated.image || undefined,
      },
      create: {
        email: validated.email,
        name: validated.name || null,
        image: validated.image || null,
        timezone: 'UTC', // Will be updated from device
      },
    });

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

    return NextResponse.json({
      token,
      user: {
        id: user.id,
        email: user.email,
        name: user.name,
        image: user.image,
        timezone: user.timezone,
        onboardingCompleted: user.onboardingCompleted,
      },
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json(
        { error: 'Invalid request data', details: error.errors },
        { status: 400 }
      );
    }
    console.error('Mobile auth error:', error);
    return NextResponse.json(
      { error: 'Authentication failed' },
      { status: 500 }
    );
  }
}

