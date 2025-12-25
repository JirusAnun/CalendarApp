import OpenAI from 'openai';

const openai = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

export interface ContextSuggestion {
  name: string;
  description: string;
  availabilityRules: {
    daysOfWeek: number[];
    timeRanges: { start: string; end: string }[];
  };
}

export async function generateContextSuggestion(userInput: string): Promise<ContextSuggestion> {
  const prompt = `You are an AI assistant helping users create booking contexts for a personal scheduling app. 

A booking context represents a type of activity or relationship (e.g., "Family", "Work", "Study", "Friends", "Gym", "Therapy").

Based on the user's description: "${userInput}"

Generate a context suggestion with:
1. A clear, concise name (2-4 words)
2. A brief description (1-2 sentences)
3. Reasonable default availability rules:
   - daysOfWeek: array of numbers (0-6, Sunday=0) representing typical days
   - timeRanges: array of {start: "HH:mm", end: "HH:mm"} in 24-hour format

Return ONLY a valid JSON object in this exact format:
{
  "name": "Context Name",
  "description": "Brief description",
  "availabilityRules": {
    "daysOfWeek": [1, 2, 3, 4, 5],
    "timeRanges": [
      {"start": "09:00", "end": "17:00"}
    ]
  }
}

Make the availability rules realistic and practical for the context type.`;

  try {
    const completion = await openai.chat.completions.create({
      model: 'gpt-4-turbo-preview',
      messages: [
        {
          role: 'system',
          content: 'You are a helpful assistant that generates booking context suggestions in JSON format only.',
        },
        {
          role: 'user',
          content: prompt,
        },
      ],
      temperature: 0.7,
      response_format: { type: 'json_object' },
    });

    const content = completion.choices[0]?.message?.content;
    if (!content) {
      throw new Error('No response from OpenAI');
    }

    const parsed = JSON.parse(content) as ContextSuggestion;

    // Validate the response
    if (!parsed.name || !parsed.description || !parsed.availabilityRules) {
      throw new Error('Invalid response format from OpenAI');
    }

    // Ensure daysOfWeek is an array of numbers
    if (!Array.isArray(parsed.availabilityRules.daysOfWeek)) {
      parsed.availabilityRules.daysOfWeek = [1, 2, 3, 4, 5]; // Default weekdays
    }

    // Ensure timeRanges is an array
    if (!Array.isArray(parsed.availabilityRules.timeRanges)) {
      parsed.availabilityRules.timeRanges = [{ start: '09:00', end: '17:00' }]; // Default hours
    }

    return parsed;
  } catch (error) {
    console.error('OpenAI API error:', error);
    throw new Error('Failed to generate context suggestion');
  }
}

