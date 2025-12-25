import { NextRequest, NextResponse } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { calculateAvailability, formatSlotForTimezone } from '@/lib/availability';
import { z } from 'zod';

const availabilitySchema = z.object({
  userId: z.string(),
  contextId: z.string().optional(),
  startDate: z.string().datetime(),
  endDate: z.string().datetime(),
  timezone: z.string().default('UTC'),
  duration: z.number().min(15).max(480).optional().default(60),
});

export async function GET(request: NextRequest) {
  try {
    const session = await getServerSession(authOptions);
    const { searchParams } = new URL(request.url);

    const params = {
      userId: searchParams.get('userId') || session?.user?.id,
      contextId: searchParams.get('contextId') || undefined,
      startDate: searchParams.get('startDate') || new Date().toISOString(),
      endDate: searchParams.get('endDate') || new Date(Date.now() + 7 * 24 * 60 * 60 * 1000).toISOString(),
      timezone: searchParams.get('timezone') || 'UTC',
      duration: searchParams.get('duration') ? parseInt(searchParams.get('duration')!) : 60,
    };

    // Validate params
    const validated = availabilitySchema.parse(params);

    if (!validated.userId) {
      return NextResponse.json({ error: 'User ID is required' }, { status: 400 });
    }

    // Check authorization - user can only view their own availability
    // For public booking pages, we'll allow viewing without auth
    if (session && session.user?.id !== validated.userId) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 403 });
    }

    const slots = await calculateAvailability({
      userId: validated.userId,
      contextId: validated.contextId,
      startDate: new Date(validated.startDate),
      endDate: new Date(validated.endDate),
      timezone: validated.timezone,
      duration: validated.duration,
    });

    // Format slots for response
    // Format slots for response
    // We strictly return UTC timestamps. The frontend uses browser local time to display them,
    // or typically we might want to respect the booking page timezone if strictly requested,
    // but standard practice is API returns UTC.
    const formattedSlots = slots
      .filter((slot) => slot.available)
      .map((slot) => ({
        start: slot.start.toISOString(),
        end: slot.end.toISOString(),
      }));

    return NextResponse.json({
      slots: formattedSlots,
      timezone: validated.timezone,
    });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request parameters', details: error.errors }, { status: 400 });
    }
    console.error('Availability calculation error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

