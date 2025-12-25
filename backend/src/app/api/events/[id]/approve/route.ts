import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';

const approveEventSchema = z.object({
  action: z.enum(['approve', 'reject']),
});

export async function POST(
  request: NextRequest,
  { params }: { params: { id: string } }
) {
  try {
    const user = await authenticateRequest(request);

    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const body = await request.json();
    const validated = approveEventSchema.parse(body);

    // Verify ownership
    const existing = await prisma.event.findFirst({
      where: {
        id: params.id,
        userId: user.id,
        status: 'pending', // Only pending events can be approved/rejected
      },
    });

    if (!existing) {
      return NextResponse.json(
        { error: 'Event not found or not pending' },
        { status: 404 }
      );
    }

    // Update status based on action
    const newStatus = validated.action === 'approve' ? 'confirmed' : 'rejected';

    // If approving, check for conflicts with confirmed events
    if (newStatus === 'confirmed') {
      const conflictingEvents = await prisma.event.findMany({
        where: {
          userId: user.id,
          id: { not: params.id },
          status: 'confirmed',
          OR: [
            {
              startTime: { lt: existing.endTime },
              endTime: { gt: existing.startTime },
            },
          ],
        },
      });

      if (conflictingEvents.length > 0) {
        return NextResponse.json(
          { error: 'Time slot is already booked by another confirmed event' },
          { status: 409 }
        );
      }
    }

    const event = await prisma.event.update({
      where: { id: params.id },
      data: { status: newStatus },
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
      return NextResponse.json(
        { error: 'Invalid request data', details: error.errors },
        { status: 400 }
      );
    }
    console.error('Approve/reject event error:', error);
    return NextResponse.json(
      { error: 'Internal server error' },
      { status: 500 }
    );
  }
}

