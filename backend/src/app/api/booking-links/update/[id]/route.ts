import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const updateBookingLinkSchema = z.object({
  contexts: z.array(z.string()).min(1).optional(),
  expiresAt: z.string().datetime().optional().nullable(),
  maxBookings: z.number().min(1).optional().nullable(),
});

export async function PUT(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const user = await authenticateRequest(request);

    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    // Verify ownership
    const existing = await prisma.bookingLink.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!existing) {
      return NextResponse.json({ error: 'Booking link not found' }, { status: 404 });
    }

    const body = await request.json();
    const validated = updateBookingLinkSchema.parse(body);

    // If contexts are being updated, verify they belong to user and are enabled
    if (validated.contexts) {
      const contexts = await prisma.context.findMany({
        where: {
          id: { in: validated.contexts },
          userId: user.id,
          enabled: true,
          visibility: 'public',
        },
      });

      if (contexts.length !== validated.contexts.length) {
        return NextResponse.json(
          { error: 'One or more contexts not found, disabled, or not public' },
          { status: 404 }
        );
      }
    }

    const bookingLink = await prisma.bookingLink.update({
      where: { id: params.id },
      data: {
        ...(validated.contexts && { contexts: validated.contexts }),
        ...(validated.expiresAt !== undefined && {
          expiresAt: validated.expiresAt ? new Date(validated.expiresAt) : null,
        }),
        ...(validated.maxBookings !== undefined && { maxBookings: validated.maxBookings }),
      },
    });

    return NextResponse.json(bookingLink);
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json(
        { error: 'Invalid request data', details: error.errors },
        { status: 400 }
      );
    }
    console.error('Update booking link error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

