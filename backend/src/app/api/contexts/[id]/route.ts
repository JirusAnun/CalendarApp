import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const updateContextSchema = z.object({
  name: z.string().min(1).optional(),
  description: z.string().optional(),
  enabled: z.boolean().optional(),
  visibility: z.enum(['public', 'private']).optional(),
  availabilityRules: z.object({
    daysOfWeek: z.array(z.number().min(0).max(6)),
    timeRanges: z.array(z.object({
      start: z.string().regex(/^([0-1][0-9]|2[0-3]):[0-5][0-9]$/),
      end: z.string().regex(/^([0-1][0-9]|2[0-3]):[0-5][0-9]$/),
    })),
  }).optional(),
  minNotice: z.number().min(0).optional(),
  maxBookingsPerDay: z.number().min(1).optional(),
  bufferBefore: z.number().min(0).optional(),
  bufferAfter: z.number().min(0).optional(),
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

    const context = await prisma.context.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!context) {
      return NextResponse.json({ error: 'Context not found' }, { status: 404 });
    }

    return NextResponse.json(context);
  } catch (error) {
    console.error('Get context error:', error);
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
    const existing = await prisma.context.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!existing) {
      return NextResponse.json({ error: 'Context not found' }, { status: 404 });
    }

    const body = await request.json();
    const validated = updateContextSchema.parse(body);

    const context = await prisma.context.update({
      where: { id: params.id },
      data: {
        ...validated,
        ...(validated.availabilityRules ? { availabilityRules: validated.availabilityRules as any } : {}),
      },
    });

    return NextResponse.json(context);
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Update context error:', error);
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
    const existing = await prisma.context.findFirst({
      where: {
        id: params.id,
        userId: user.id,
      },
    });

    if (!existing) {
      return NextResponse.json({ error: 'Context not found' }, { status: 404 });
    }

    // Delete all events for this context first
    // This is needed because of the database constraint
    const deletedEvents = await prisma.event.deleteMany({
      where: {
        contextId: params.id,
      },
    });

    console.log(`Deleted ${deletedEvents.count} events for context ${params.id}`);

    // Now delete the context (hard delete)
    await prisma.context.delete({
      where: { id: params.id },
    });

    console.log(`Successfully deleted context ${params.id}`);
    return NextResponse.json({ message: 'Context deleted', deleted: true });
  } catch (error) {
    console.error('Delete context error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

