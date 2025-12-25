import { NextRequest, NextResponse } from 'next/server';
import { getServerSession } from 'next-auth';
import { authOptions } from '@/lib/auth';
import { generateContextSuggestion } from '@/lib/ai';
import { z } from 'zod';

const aiContextSchema = z.object({
  description: z.string().min(10).max(500),
});

export async function POST(request: NextRequest) {
  try {
    const session = await getServerSession(authOptions);
    
    if (!session?.user?.id) {
      return NextResponse.json({ error: 'Unauthorized' }, { status: 401 });
    }

    if (!process.env.OPENAI_API_KEY) {
      return NextResponse.json({ error: 'AI service not configured' }, { status: 503 });
    }

    const body = await request.json();
    const validated = aiContextSchema.parse(body);

    const suggestion = await generateContextSuggestion(validated.description);

    return NextResponse.json(suggestion);
  } catch (error) {
    if (error instanceof z.ZodError) {
      return NextResponse.json({ error: 'Invalid request data', details: error.errors }, { status: 400 });
    }
    console.error('AI context generation error:', error);
    return NextResponse.json({ error: 'Failed to generate context suggestion' }, { status: 500 });
  }
}

