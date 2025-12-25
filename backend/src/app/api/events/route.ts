import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const createEventSchema = z.object({
  contextId: z.string(),
  title: z.string().min(1),
  startTime: z.string().datetime(),
  endTime: z.string().datetime(),
  notes: z.string().optional(),
  bookerEmail: z.string().email().optional(),
  bookerName: z.string().optional(),
});

export async function GET(request: NextRequest) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const { searchParams } = new URL(request.url);
    const startDate = searchParams.get('startDate');
    const endDate = searchParams.get('endDate');
    const contextId = searchParams.get('contextId');
    const status = searchParams.get('status'); // Allow filtering by status

    const where: any = {
      userId: user.id,
    };

    // If status is specified, use it; otherwise default to confirmed for calendar view
    if (status) {
      where.status = status;
    } else {
      where.status = 'confirmed'; // Default to confirmed for calendar
    }

    if (startDate) {
      where.startTime = { ...where.startTime, gte: new Date(startDate) };
    }
    if (endDate) {
      where.endTime = { ...where.endTime, lte: new Date(endDate) };
    }
    if (contextId) {
      where.contextId = contextId;
    }

    const events = await prisma.event.findMany({
      where,
      include: {
        context: {
          select: {
            id: true,
            name: true,
            description: true,
          },
        },
      },
      orderBy: { startTime: 'asc' },
    });

    return NextResponse.json(events);
  } catch (error) {
    console.error('Get events error:', error);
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
    const validated = createEventSchema.parse(body);

    // Verify context belongs to user
    const context = await prisma.context.findFirst({
      where: {
        id: validated.contextId,
        userId: user.id,
        enabled: true,
      },
    });

    if (!context) {
      return NextResponse.json({ error: 'Context not found or disabled' }, { status: 404 });
    }

    // Check for conflicts
    const conflictingEvents = await prisma.event.findMany({
      where: {
        userId: user.id,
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

    const event = await prisma.event.create({
      data: {
        ...validated,
        userId: user.id,
        startTime: new Date(validated.startTime),
        endTime: new Date(validated.endTime),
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

    return NextResponse.json(event, { status: 201 });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Create event error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

