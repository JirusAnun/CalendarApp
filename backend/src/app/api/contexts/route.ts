import { NextRequest, NextResponse } from 'next/server';
import { authenticateRequest } from '@/lib/auth-utils';
import { prisma } from '@/lib/db';
import { z } from 'zod';
import { ContextInput } from '@/types';

const createContextSchema = z.object({
  name: z.string().min(1),
  description: z.string().optional(),
  enabled: z.boolean().optional().default(true),
  visibility: z.enum(['public', 'private']).optional().default('public'),
  availabilityRules: z.object({
    daysOfWeek: z.array(z.number().min(0).max(6)),
    timeRanges: z.array(z.object({
      start: z.string().regex(/^([0-1][0-9]|2[0-3]):[0-5][0-9]$/),
      end: z.string().regex(/^([0-1][0-9]|2[0-3]):[0-5][0-9]$/),
    })),
  }),
  minNotice: z.number().min(0).optional(),
  maxBookingsPerDay: z.number().min(1).optional(),
  bufferBefore: z.number().min(0).optional(),
  bufferAfter: z.number().min(0).optional(),
});

const updateContextSchema = createContextSchema.partial();

export async function GET(request: NextRequest) {
  try {
    const user = await authenticateRequest(request);
    
    if (!user) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    const contexts = await prisma.context.findMany({
      where: { userId: user.id },
      orderBy: { createdAt: 'desc' },
    });

    return NextResponse.json(contexts);
  } catch (error) {
    console.error('Get contexts error:', error);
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
    const validated = createContextSchema.parse(body);

    const context = await prisma.context.create({
      data: {
        ...validated,
        userId: user.id,
        availabilityRules: validated.availabilityRules as any,
      },
    });

    return NextResponse.json(context, { status: 201 });
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('Create context error:', error);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}

