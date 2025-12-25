import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const bookEventSchema = z.object({
  contextId: z.string(),
  startTime: z.string().datetime(),
  endTime: z.string().datetime(),
  bookerName: z.string().min(1),
  bookerEmail: z.string().email(),
  notes: z.string().optional(),
});

export async function POST(
  request: NextRequest,
  { params }: { params: { slug: string } }
) {
  try {
    const body = await request.json();
    const validated = bookEventSchema.parse(body);

    // Get booking link
    const bookingLink = await prisma.bookingLink.findUnique({
      where: { slug: params.slug },
    });

    if (!bookingLink) {
      return NextResponse.json({ error: 'Booking link not found' }, { status: 404 });
    }

    // Check if expired
    if (bookingLink.expiresAt && new Date(bookingLink.expiresAt) < new Date()) {
      return NextResponse.json({ error: 'Booking link has expired' }, { status: 410 });
    }

    // Check max bookings
    if (bookingLink.maxBookings && bookingLink.bookingCount >= bookingLink.maxBookings) {
      return NextResponse.json({ error: 'Maximum bookings reached' }, { status: 403 });
    }

    // Verify context is in booking link
    if (!bookingLink.contexts.includes(validated.contextId)) {
      return NextResponse.json({ error: 'Invalid context for this booking link' }, { status: 400 });
    }

    // Verify context exists and is enabled
    const context = await prisma.context.findFirst({
      where: {
        id: validated.contextId,
        userId: bookingLink.userId,
        enabled: true,
        visibility: 'public',
      },
    });

    if (!context) {
      return NextResponse.json({ error: 'Context not found or not available' }, { status: 404 });
    }

    // Check for conflicts
    const conflictingEvents = await prisma.event.findMany({
      where: {
        userId: bookingLink.userId,
        status: 'confirmed',
        OR: [
          {
            startTime: { lt: new Date(validated.endTime) },
            endTime: { gt: new Date(validated.startTime) },
          },
        ],
      },
    });

    if (conflictingEvents.length > 0) {
      return NextResponse.json({ error: 'Time slot is already booked' }, { status: 409 });
    }

        // Create event with pending status (requires approval)
        const event = await prisma.event.create({
          data: {
            userId: bookingLink.userId,
            contextId: validated.contextId,
            title: `Booking with ${validated.bookerName}`,
            startTime: new Date(validated.startTime),
            endTime: new Date(validated.endTime),
            bookerName: validated.bookerName,
            bookerEmail: validated.bookerEmail,
            notes: validated.notes,
            status: 'pending', // New bookings require approval
          },
      include: {
        context: {
          select: {
            id: true,
            name: true,
            description: true,
          },
        },
      },
    });

    // Update booking count
    await prisma.bookingLink.update({
      where: { id: bookingLink.id },
      data: { bookingCount: { increment: 1 } },
    });

    return NextResponse.json(event, { status: 201 });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Book event error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

