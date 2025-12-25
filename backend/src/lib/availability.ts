import { startOfDay, addDays, addMinutes, isAfter, isBefore, parse, format } from 'date-fns';
import { zonedTimeToUtc, utcToZonedTime } from 'date-fns-tz';
import { prisma } from './db';
import { AvailabilityRule } from '@/types';

export interface TimeSlot {
  start: Date;
  end: Date;
  available: boolean;
}

export interface AvailabilityParams {
  userId: string;
  contextId?: string;
  startDate: Date;
  endDate: Date;
  timezone: string;
  duration?: number; // minutes, default 60
}

/**
 * Calculate available time slots for a user based on context rules and existing events
 */
export async function calculateAvailability(params: AvailabilityParams): Promise<TimeSlot[]> {
  const {
    userId,
    contextId,
    startDate,
    endDate,
    timezone,
    duration = 60,
  } = params;

  // Get user's contexts
  const contexts = await prisma.context.findMany({
    where: {
      userId,
      enabled: true,
      ...(contextId ? { id: contextId } : {}),
    },
  });

  if (contexts.length === 0) {
    return [];
  }

  // Get existing events in the date range
  const events = await prisma.event.findMany({
    where: {
      userId,
      status: { in: ['confirmed', 'pending'] },
      // events that overlap with [startDate, endDate]
      startTime: { lt: endDate },
      endTime: { gt: startDate },
    },
    orderBy: { startTime: 'asc' },
  });

  // Get user's default availability (if any)
  const user = await prisma.user.findUnique({
    where: { id: userId },
  });

  // Generate all possible time slots
  const slots: TimeSlot[] = [];
  const currentDate = startOfDay(startOfDay(startDate));
  const finalDate = startOfDay(addDays(endDate, 1));

  let current = currentDate;
  while (isBefore(current, finalDate)) {
    // Check each context's availability rules
    for (const context of contexts) {
      const rules = context.availabilityRules as unknown as AvailabilityRule;

      // Check if this day matches any rule
      const dayOfWeek = current.getDay();
      if (!rules.daysOfWeek.includes(dayOfWeek)) {
        continue;
      }

      // Generate slots for each time range in this context
      for (const timeRange of rules.timeRanges) {
        const dateStr = format(current, 'yyyy-MM-dd');
        const startStr = `${dateStr} ${timeRange.start}`;
        const endStr = `${dateStr} ${timeRange.end}`;

        // Convert to user's timezone
        const zonedStart = zonedTimeToUtc(startStr, timezone);
        const zonedEnd = zonedTimeToUtc(endStr, timezone);

        // Generate slots of the specified duration
        let slotTime = zonedStart;
        while (isBefore(addMinutes(slotTime, duration), zonedEnd)) {
          const slotEndTime = addMinutes(slotTime, duration);

          const now = new Date();

          // Check if slot is in the past (don't show past slots)
          if (!isAfter(slotTime, now)) {
            slotTime = addMinutes(slotTime, 15); // Move to next 15-minute slot
            continue;
          }

          // Check minimum notice - but be more lenient for today's slots
          // If minNotice is set, only apply it if the slot is not today
          if (context.minNotice) {
            const slotDate = startOfDay(slotTime);
            const today = startOfDay(now);
            const isToday = slotDate.getTime() === today.getTime();

            // For today's slots, only require that the slot is in the future
            // For future days, apply the full minNotice requirement
            if (!isToday) {
              const minStartTime = addMinutes(now, context.minNotice);
              if (isBefore(slotTime, minStartTime)) {
                slotTime = addMinutes(slotTime, 15); // Move to next 15-minute slot
                continue;
              }
            }
          }

          // Check if slot conflicts with existing events
          const hasConflict = events.some((event) => {
            const eventStart = new Date(event.startTime);
            const eventEnd = new Date(event.endTime);

            // Apply buffers if specified
            const bufferBefore = context.bufferBefore || 0;
            const bufferAfter = context.bufferAfter || 0;

            const bufferedEventStart = addMinutes(eventStart, -bufferBefore);
            const bufferedEventEnd = addMinutes(eventEnd, bufferAfter);

            // Check overlap: (StartA < EndB) and (EndA > StartB)
            return slotTime < bufferedEventEnd && slotEndTime > bufferedEventStart;
          });

          // Check max bookings per day
          let dayBookingCount = 0;
          if (context.maxBookingsPerDay) {
            const dayStart = startOfDay(slotTime);
            const dayEnd = addDays(dayStart, 1);
            dayBookingCount = events.filter((e) => {
              const eventDate = new Date(e.startTime);
              return isAfter(eventDate, dayStart) && isBefore(eventDate, dayEnd);
            }).length;
          }

          const isAvailable = !hasConflict &&
            (!context.maxBookingsPerDay || dayBookingCount < context.maxBookingsPerDay);

          slots.push({
            start: slotTime,
            end: slotEndTime,
            available: isAvailable,
          });

          slotTime = addMinutes(slotTime, 15); // Next 15-minute slot
        }
      }
    }

    current = addDays(current, 1);
  }

  // Remove duplicates and sort
  const uniqueSlots = slots.filter((slot, index, self) =>
    index === self.findIndex((s) =>
      s.start.getTime() === slot.start.getTime() &&
      s.end.getTime() === slot.end.getTime()
    )
  );

  return uniqueSlots.sort((a, b) => a.start.getTime() - b.start.getTime());
}

/**
 * Convert UTC dates to timezone-aware strings
 */
export function formatSlotForTimezone(slot: TimeSlot, timezone: string): { start: string; end: string } {
  const zonedStart = utcToZonedTime(slot.start, timezone);
  const zonedEnd = utcToZonedTime(slot.end, timezone);

  return {
    start: zonedStart.toISOString(),
    end: zonedEnd.toISOString(),
  };
}

