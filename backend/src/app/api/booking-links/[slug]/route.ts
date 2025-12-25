import { NextRequest, NextResponse } from 'next/server';
import { prisma } from '@/lib/db';

export async function GET(
  request: NextRequest,
  { params }: { params: { slug: string } }
) {
  try {
    const bookingLink = await prisma.bookingLink.findUnique({
      where: { slug: params.slug },
      include: {
        user: {
          select: {
            id: true,
            name: true,
            image: true,
            timezone: true,
          },
        },
      },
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

    // Get contexts
    const contexts = await prisma.context.findMany({
      where: {
        id: { in: bookingLink.contexts },
        enabled: true,
        visibility: 'public',
      },
      select: {
        id: true,
        name: true,
        description: true,
        availabilityRules: true,
      },
    });

    return NextResponse.json({
      ...bookingLink,
      contexts: contexts,
    });
  } catch (error) {
    console.error('Get booking link error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

