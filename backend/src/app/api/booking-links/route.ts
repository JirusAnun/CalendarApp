import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';
import { nanoid } from 'nanoid';

const createBookingLinkSchema = z.object({
  contexts: z.array(z.string()).min(1),
  expiresAt: z.string().datetime().optional(),
  maxBookings: z.number().min(1).optional(),
});

export async function GET(request: NextRequest) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const bookingLinks = await prisma.bookingLink.findMany({
      where: { userId: user.id },
      orderBy: { createdAt: 'desc' },
    });

    return NextResponse.json(bookingLinks);
  } catch (error) {
    console.error('Get booking links error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

export async function POST(request: NextRequest) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const body = await request.json();
    const validated = createBookingLinkSchema.parse(body);

    // Verify all contexts belong to user and are enabled
    const contexts = await prisma.context.findMany({
      where: {
        id: { in: validated.contexts },
        userId: user.id,
        enabled: true,
      },
    });

    if (contexts.length !== validated.contexts.length) {
      return NextResponse.json({ error: 'One or more contexts not found or disabled' }, { status: 404 });
    }

    // Generate unique slug
    const slug = nanoid(10);

    const bookingLink = await prisma.bookingLink.create({
      data: {
        userId: user.id,
        slug,
        contexts: validated.contexts,
        expiresAt: validated.expiresAt ? new Date(validated.expiresAt) : null,
        maxBookings: validated.maxBookings || null,
      },
    });

    return NextResponse.json(bookingLink, { status: 201 });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Create booking link error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

