export interface AvailabilityRule {
  daysOfWeek: number[]; // 0-6, Sunday = 0
  timeRanges: {
    start: string; // HH:mm format
    end: string; // HH:mm format
  }[];
}

export interface ContextInput {
  name: string;
  description?: string;
  enabled?: boolean;
  visibility?: 'public' | 'private';
  availabilityRules: AvailabilityRule;
  minNotice?: number;
  maxBookingsPerDay?: number;
  bufferBefore?: number;
  bufferAfter?: number;
}

export interface EventInput {
  contextId: string;
  title: string;
  startTime: string; // ISO 8601
  endTime: string; // ISO 8601
  notes?: string;
  bookerEmail?: string;
  bookerName?: string;
}

export interface BookingLinkInput {
  contexts: string[];
  expiresAt?: string; // ISO 8601
  maxBookings?: number;
}

export interface AvailabilitySlot {
  start: string; // ISO 8601
  end: string; // ISO 8601
  available: boolean;
}

export interface AvailabilityResponse {
  slots: AvailabilitySlot[];
  timezone: string;
}

