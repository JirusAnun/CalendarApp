import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { NextResponse } from 'next/server';
import { prisma } from '@/lib/db';
import jwt from 'jsonwebtoken';

export async function POST() {
  const session = await getServerSession(authOptions);
  
  if (!session || !session.user) {
    return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
  }

  // Get user from database
  const user = await prisma.user.findUnique({
    where: { id: session.user.id },
  });

  if (!user) {
    return NextResponse.json({ error: 'User not found' }, { status: 404 });
  }

  // Generate JWT token for mobile app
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
}

