import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const updateEventSchema = z.object({
  title: z.string().min(1).optional(),
  startTime: z.string().datetime().optional(),
  endTime: z.string().datetime().optional(),
  notes: z.string().optional(),
  status: z.enum(['confirmed', 'cancelled']).optional(),
});

export async function GET(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const event = await prisma.event.findFirst({
      where: {
        id: params.id,
        userId: user.id,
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

    if (!event) {
      return NextResponse.json({ error: 'Event not found' }, { status: 404 });
    }

    return NextResponse.json(event);
  } catch (error) {
    console.error('Get event error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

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
    const existing = await prisma.event.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!existing) {
      return NextResponse.json({ error: 'Event not found' }, { status: 404 });
    }

    const body = await request.json();
    const validated = updateEventSchema.parse(body);

    // If rescheduling, check for conflicts
    if (validated.startTime || validated.endTime) {
      const startTime = validated.startTime ? new Date(validated.startTime) : existing.startTime;
      const endTime = validated.endTime ? new Date(validated.endTime) : existing.endTime;

      const conflictingEvents = await prisma.event.findMany({
        where: {
          userId: user.id,
          id: { not: params.id },
          status: 'confirmed',
          OR: [
            {
              startTime: { lt: endTime },
              endTime: { gt: startTime },
            },
          ],
        },
      });

      if (conflictingEvents.length > 0) {
        return NextResponse.json({ error: 'Time slot is already booked' }, { status: 409 });
      }
    }

    const event = await prisma.event.update({
      where: { id: params.id },
      data: {
        ...validated,
        ...(validated.startTime ? { startTime: new Date(validated.startTime) } : {}),
        ...(validated.endTime ? { endTime: new Date(validated.endTime) } : {}),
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

    return NextResponse.json(event);
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Update event error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

export async function DELETE(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    // Verify ownership
    const existing = await prisma.event.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!existing) {
      return NextResponse.json({ error: 'Event not found' }, { status: 404 });
    }

    // Soft delete by setting status to cancelled
    await prisma.event.update({
      where: { id: params.id },
      data: { status: 'cancelled' },
    });

    return NextResponse.json({ message: 'Event cancelled' });
  } catch (error) {
    console.error('Delete event error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

