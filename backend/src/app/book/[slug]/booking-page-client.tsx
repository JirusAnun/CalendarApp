'use client';

import { useEffect, useState, useRef } from 'react';

interface BookingLink {
  id: string;
  slug: string;
  contexts: string[];
  user: {
    id: string;
    name: string | null;
    image: string | null;
    timezone: string;
  };
}

interface Context {
  id: string;
  name: string;
  description: string | null;
  availabilityRules: any;
}

interface TimeSlot {
  start: string;
  end: string;
  available: boolean;
}

// Helper to check if a range is fully covered by available slots
const isRangeAvailable = (start: Date, durationMinutes: number, availableSlots: Set<number>) => {
  const steps = durationMinutes / 15;
  for (let i = 0; i < steps; i++) {
    const checkTime = new Date(start.getTime() + i * 15 * 60000);
    if (!availableSlots.has(checkTime.getTime())) {
      return false;
    }
  }
  return true;
};

export default function BookingPageClient({ slug }: { slug: string }) {
  const [bookingLink, setBookingLink] = useState<BookingLink | null>(null);
  const [contexts, setContexts] = useState<Context[]>([]);
  const [selectedContextId, setSelectedContextId] = useState<string | null>(null);

  // All 15-minute atomic free slots timestamps
  const [availableSlotsSet, setAvailableSlotsSet] = useState<Set<number>>(new Set());

  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  // Booking State
  const [bookingDuration, setBookingDuration] = useState(60); // minutes
  const [selectedDate, setSelectedDate] = useState<Date | null>(null);
  const [bookingStartTime, setBookingStartTime] = useState<Date | null>(null); // The start of the blue box

  // Form State
  const [bookerName, setBookerName] = useState('');
  const [bookerEmail, setBookerEmail] = useState('');
  const [notes, setNotes] = useState('');
  const [isBooking, setIsBooking] = useState(false);

  // Calendar View State
  const [weekStartDate, setWeekStartDate] = useState(() => {
    const d = new Date();
    d.setDate(d.getDate() + 1); // Start tomorrow
    d.setHours(0, 0, 0, 0);
    return d;
  });

  const scrollRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    loadBookingLink();
  }, [slug]);

  useEffect(() => {
    if (selectedContextId && bookingLink) {
      loadAvailability();
    }
  }, [selectedContextId, bookingLink, weekStartDate]);

  async function loadBookingLink() {
    try {
      setIsLoading(true);
      const response = await fetch(`/api/booking-links/${slug}`);
      if (!response.ok) throw new Error('Failed to load booking link');
      const data = await response.json();
      setBookingLink(data);
      setContexts(data.contexts || []);
      setIsLoading(false);
    } catch (err) {
      setError('Failed to load booking link');
      setIsLoading(false);
    }
  }

  async function loadAvailability() {
    if (!selectedContextId || !bookingLink) return;

    try {
      // Load 7 days from weekStartDate
      const startDate = new Date(weekStartDate);
      const endDate = new Date(weekStartDate.getTime() + 7 * 24 * 60 * 60 * 1000);

      // ALWAYS fetch atomic 15-minute slots to build the "map" of free time
      // Default to Asia/Bangkok if UTC/missing, as the user is likely in Thailand and hasn't configured the profile.
      const hostTimezone = (bookingLink.user.timezone && bookingLink.user.timezone !== 'UTC')
        ? bookingLink.user.timezone
        : 'Asia/Bangkok';

      const response = await fetch(
        `/api/availability?userId=${bookingLink.user.id}&contextId=${selectedContextId}&startDate=${startDate.toISOString()}&endDate=${endDate.toISOString()}&timezone=${hostTimezone}&duration=15`
      );

      if (response.ok) {
        const data = await response.json();
        const slots: TimeSlot[] = data.slots || [];
        // Convert to Set of timestamps for O(1) lookup
        const stamps = new Set<number>();
        slots.forEach(s => stamps.add(new Date(s.start).getTime()));
        setAvailableSlotsSet(stamps);
      }
    } catch (err) {
      console.error('Failed to load availability:', err);
    }
  }

  // Drag Logic
  const handleSlotClick = (date: Date, hour: number, minute: number) => {
    const clickedTime = new Date(date);
    clickedTime.setHours(hour, minute, 0, 0);

    // Check if this slot is available
    if (availableSlotsSet.has(clickedTime.getTime())) {
      setBookingStartTime(clickedTime);
      setSelectedDate(date);
    }
  };

  // Dragging Implementation
  const isDraggingRef = useRef(false);
  const dragStartPosRef = useRef({ x: 0, y: 0 }); // Track X and Y
  const originalStartTimeRef = useRef<number>(0);
  const isResizingRef = useRef(false);
  const originalDurationRef = useRef(0);
  const gridRef = useRef<HTMLDivElement>(null); // Ref for the grid container

  const onDragStart = (e: React.MouseEvent, type: 'move' | 'resize') => {
    if (!bookingStartTime) return;
    e.stopPropagation();
    e.preventDefault();
    isDraggingRef.current = true;
    dragStartPosRef.current = { x: e.clientX, y: e.clientY };

    if (type === 'move') {
      originalStartTimeRef.current = bookingStartTime.getTime();
      isResizingRef.current = false;
    } else {
      originalDurationRef.current = bookingDuration;
      isResizingRef.current = true;
    }

    document.addEventListener('mousemove', onMouseMove);
    document.addEventListener('mouseup', onMouseUp);
  };

  const onMouseMove = (e: MouseEvent) => {
    if (!isDraggingRef.current) return;

    const dy = e.clientY - dragStartPosRef.current.y;
    const dx = e.clientX - dragStartPosRef.current.x;

    if (isResizingRef.current) {
      // Resize: Change duration (Y-axis only effectively, usually resize is vertical)
      const steps = Math.round(dy / 15); // 15px steps (1px = 1min? No 60px=60min -> 1px=1min)
      const newDuration = Math.max(15, originalDurationRef.current + steps * 15);
      setBookingDuration(newDuration);
    } else {
      // Move: Change start time (Y-axis) AND Day (X-axis)

      // Y-Axis (Time)
      const timeSteps = Math.round(dy / 15);

      // X-Axis (Day) - We need column width
      let daySteps = 0;
      if (gridRef.current) {
        // Grid cols are 60px fixed + 5 flexible.
        // We are dragging inside the "Overlay Layer" which starts at left: 60px.
        // So the width of that overlay is total - 60.
        // Divide by 5 to get col width.
        const overlayWidth = gridRef.current.scrollWidth - 60;
        const colWidth = overlayWidth / 5;
        daySteps = Math.round(dx / colWidth);
      }

      const newTime = new Date(originalStartTimeRef.current + timeSteps * 15 * 60000 + daySteps * 24 * 60 * 60 * 1000);
      setBookingStartTime(newTime);
    }
  };

  const onMouseUp = () => {
    isDraggingRef.current = false;
    isResizingRef.current = false;
    document.removeEventListener('mousemove', onMouseMove);
    document.removeEventListener('mouseup', onMouseUp);
  };

  async function handleBooking() {
    if (!bookingStartTime || !selectedContextId || !bookerName || !bookerEmail) {
      alert('Please fill in all required fields');
      return;
    }

    // Double check availability
    if (!isRangeAvailable(bookingStartTime, bookingDuration, availableSlotsSet)) {
      alert('The selected time range is not fully available. Please adjust your selection.');
      return;
    }

    try {
      setIsBooking(true);
      const endTime = new Date(bookingStartTime.getTime() + bookingDuration * 60000);

      const response = await fetch(`/api/booking-links/${slug}/book`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          contextId: selectedContextId,
          startTime: bookingStartTime.toISOString(),
          endTime: endTime.toISOString(),
          bookerName,
          bookerEmail,
          notes: notes || undefined,
        }),
      });

      if (!response.ok) {
        const error = await response.json();
        alert(error.error || 'Failed to book time slot');
        setIsBooking(false);
        return;
      }

      alert('Booking request submitted! The host will review and confirm your booking.');
      setBookingStartTime(null);
      setBookerName('');
      setBookerEmail('');
      setNotes('');
      loadAvailability();
      setIsBooking(false);
    } catch (err) {
      alert('Failed to book time slot. Please try again.');
      setIsBooking(false);
    }
  }

  // Render Helpers
  const renderTimeGrid = () => {
    const days: Date[] = [];
    for (let i = 0; i < 5; i++) { // Show 5 days
      const d = new Date(weekStartDate);
      d.setDate(d.getDate() + i);
      days.push(d);
    }

    const hours = Array.from({ length: 13 }, (_, i) => i + 8); // 8 AM to 8 PM

    return (
      <div className="calendar-scroll-area" style={{ overflowX: 'auto', borderRadius: '8px', border: '1px solid #ccc', backgroundColor: '#fff' }}>
        <div
          ref={gridRef}
          className="calendar-grid"
          style={{
            display: 'grid',
            gridTemplateColumns: '60px repeat(5, 1fr)',
            minWidth: '600px', // Force minimum width for responsiveness
            maxHeight: '600px',
            overflowY: 'auto',
            userSelect: 'none',
            position: 'relative' // For absolute containment if needed
          }}
        >
          {/* Header Row */}
          <div style={{ height: '50px', borderBottom: '1px solid #ddd', backgroundColor: '#f9f9f9' }}></div>
          {days.map((day, i) => (
            <div key={i} style={{
              height: '50px',
              borderBottom: '1px solid #ddd',
              borderLeft: '1px solid #eee',
              display: 'flex',
              flexDirection: 'column',
              justifyContent: 'center',
              alignItems: 'center',
              backgroundColor: '#f9f9f9',
              fontWeight: 'bold'
            }}>
              <div style={{ fontSize: '14px', color: '#666' }}>{day.toLocaleDateString('en-US', { weekday: 'short' })}</div>
              <div style={{ fontSize: '16px' }}>{day.getDate()}</div>
            </div>
          ))}

          {/* Time Rows */}
          <div style={{ position: 'relative', gridColumn: '1 / -1', display: 'grid', gridTemplateColumns: '60px repeat(5, 1fr)' }}>
            {hours.map(hour => (
              <div key={hour} style={{ gridColumn: '1 / -1', height: '60px', borderBottom: '1px solid #f0f0f0', display: 'grid', gridTemplateColumns: '60px repeat(5, 1fr)' }}>
                <div style={{ borderRight: '1px solid #eee', padding: '5px', fontSize: '12px', color: '#999', textAlign: 'right' }}>
                  {hour > 12 ? `${hour - 12} PM` : `${hour} AM`}
                </div>
                {/* Columns for this hour row - Visual guides only */}
                {days.map((day, i) => (
                  <div key={`${day.toISOString()}-${hour}`} style={{ borderLeft: '1px solid #eee' }}></div>
                ))}
              </div>
            ))}

            {/* Overlay Layer for Slots and Booking Box */}
            <div style={{ position: 'absolute', top: 0, left: '60px', right: 0, bottom: 0, display: 'grid', gridTemplateColumns: 'repeat(5, 1fr)', pointerEvents: 'none' }}>
              {days.map((day, dayIndex) => {
                // Render Available Blocks
                const blocks = [];
                const startHour = 8;
                const endHour = 20;

                let currentBlockStart: number | null = null;
                let currentBlockLen = 0;

                for (let h = startHour; h <= endHour; h++) {
                  for (let m = 0; m < 60; m += 15) {
                    const t = new Date(day);
                    t.setHours(h, m, 0, 0);
                    const ts = t.getTime();

                    if (availableSlotsSet.has(ts)) {
                      if (currentBlockStart === null) {
                        currentBlockStart = (h - startHour) * 60 + m;
                      }
                      currentBlockLen += 15;
                    } else {
                      if (currentBlockStart !== null) {
                        blocks.push({ start: currentBlockStart, len: currentBlockLen });
                        currentBlockStart = null;
                        currentBlockLen = 0;
                      }
                    }
                  }
                }
                if (currentBlockStart !== null) {
                  blocks.push({ start: currentBlockStart, len: currentBlockLen });
                }

                // Check active booking intersection for this day
                let bookingSegment = null;
                if (bookingStartTime) {
                  const bookingEnd = new Date(bookingStartTime.getTime() + bookingDuration * 60000);

                  // Day boundaries (8:00 to 20:59 for visual grid, but effectively 8:00 to 21:00)
                  // Actually the grid is just visual. The logical day starts at 00:00.
                  // But visual grid is 8AM-9PM.
                  // Let's assume we map simply to the day.

                  const dayStart = new Date(day); dayStart.setHours(0, 0, 0, 0);
                  const dayEnd = new Date(day); dayEnd.setHours(23, 59, 59, 999);

                  // Check intersection
                  if (bookingStartTime < dayEnd && bookingEnd > dayStart) {
                    const overlapStart = bookingStartTime < dayStart ? dayStart : bookingStartTime;
                    const overlapEnd = bookingEnd > dayEnd ? dayEnd : bookingEnd;

                    // Convert to grid pixels (relative to 8:00 AM)
                    // If before 8am, it will be negative (hidden or clipped, which is fine/intended)
                    const minutesFrom8AM = (overlapStart.getHours() - 8) * 60 + overlapStart.getMinutes();
                    const durationMinutes = (overlapEnd.getTime() - overlapStart.getTime()) / 60000;

                    bookingSegment = {
                      top: minutesFrom8AM,
                      height: durationMinutes,
                      isStart: bookingStartTime.getTime() === overlapStart.getTime(),
                      isEnd: bookingEnd.getTime() === overlapEnd.getTime()
                    };
                  }
                }

                return (
                  <div key={dayIndex} style={{ position: 'relative', height: '100%', borderLeft: '1px solid transparent', pointerEvents: 'auto' }}>
                    {/* Render Green Free Zones */}
                    {blocks.map((b, bi) => (
                      <div key={bi}
                        onClick={(e) => {
                          const rect = e.currentTarget.getBoundingClientRect();
                          const y = e.clientY - rect.top;
                          const minsFromBlockStart = Math.floor(y);
                          const clickOffset = Math.floor(minsFromBlockStart / 15) * 15;

                          const date = new Date(day);
                          date.setHours(8, 0, 0, 0);
                          date.setTime(date.getTime() + (b.start + clickOffset) * 60000);

                          setBookingStartTime(date);
                        }}
                        style={{
                          position: 'absolute',
                          top: `${b.start}px`, // 1min = 1px
                          height: `${b.len}px`,
                          width: '100%',
                          backgroundColor: 'rgba(76, 175, 80, 0.15)',
                          borderLeft: '2px solid #4CAF50',
                          cursor: 'pointer'
                        }}
                      />
                    ))}

                    {/* Render Active Booking Segment */}
                    {bookingSegment && (
                      <div
                        onMouseDown={(e) => onDragStart(e, 'move')}
                        style={{
                          position: 'absolute',
                          top: `${bookingSegment.top}px`,
                          height: `${bookingSegment.height}px`,
                          left: '4px',
                          right: '4px',
                          backgroundColor: isRangeAvailable(bookingStartTime!, bookingDuration, availableSlotsSet) ? '#4285f4' : '#ea4335',
                          color: 'white',
                          borderRadius: '4px',
                          padding: '4px',
                          fontSize: '12px',
                          cursor: 'move',
                          boxShadow: '0 2px 5px rgba(0,0,0,0.2)',
                          zIndex: 10,
                          overflow: 'hidden'
                        }}
                      >
                        {/* Only show text on the first segment or if tall enough */}
                        {(bookingSegment.isStart || bookingSegment.height > 30) && (
                          <div style={{ fontWeight: 'bold' }}>
                            {bookingStartTime!.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}
                            -
                            {new Date(bookingStartTime!.getTime() + bookingDuration * 60000).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}
                          </div>
                        )}

                        {/* Resize Handle - Only on the END segment */}
                        {bookingSegment.isEnd && (
                          <div
                            onMouseDown={(e) => onDragStart(e, 'resize')}
                            style={{
                              position: 'absolute',
                              bottom: 0,
                              left: 0,
                              right: 0,
                              height: '10px',
                              cursor: 'ns-resize',
                              display: 'flex',
                              justifyContent: 'center',
                              alignItems: 'center'
                            }}
                          >
                            <div style={{ width: '20px', height: '3px', backgroundColor: 'rgba(255,255,255,0.5)', borderRadius: '2px' }}></div>
                          </div>
                        )}
                      </div>
                    )}
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      </div>
    );
  };

  if (isLoading) return <div style={{ padding: 50, textAlign: 'center' }}>Loading scheduler...</div>;
  if (error) return <div style={{ padding: 50, textAlign: 'center', color: 'red' }}>{error}</div>;
  if (!bookingLink) return null;

  return (
    <div style={{ maxWidth: '1000px', margin: '0 auto', padding: '24px', fontFamily: 'system-ui, sans-serif' }}>
      <style dangerouslySetInnerHTML={{
        __html: `
        .booking-layout {
          display: grid;
          grid-template-columns: minmax(0, 7fr) minmax(300px, 3fr);
          gap: 24px;
        }
        @media (max-width: 768px) {
          .booking-layout {
            grid-template-columns: 1fr;
            display: flex;
            flex-direction: column;
          }
          .calendar-scroll-area {
            /* Handled by inline styles usually but good to enforce */
          }
          h1 {
            font-size: 22px !important;
          }
          .context-chips button {
            padding: 6px 12px;
            font-size: 14px;
          }
        }
      `}} />

      <h1 style={{ fontSize: '24px', marginBottom: '8px' }}>
        Book with {bookingLink.user.name}
      </h1>

      {/* Context Selector */}
      <div className="context-chips" style={{ display: 'flex', gap: '8px', overflowX: 'auto', paddingBottom: '16px', marginBottom: '16px' }}>
        {contexts.map((context) => (
          <button
            key={context.id}
            onClick={() => { setSelectedContextId(context.id); setBookingStartTime(null); }}
            style={{
              padding: '8px 16px',
              borderRadius: '20px',
              border: selectedContextId === context.id ? '2px solid #4285f4' : '1px solid #ddd',
              backgroundColor: selectedContextId === context.id ? '#e8f0fe' : 'white',
              cursor: 'pointer',
              fontWeight: 500
            }}
          >
            {context.name}
          </button>
        ))}
      </div>

      {selectedContextId ? (
        <div className="booking-layout">
          {/* Left: Scheduler */}
          <div>
            <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '16px', alignItems: 'center', flexWrap: 'wrap', gap: '8px' }}>
              <div style={{ display: 'flex', gap: '8px' }}>
                <button onClick={() => setWeekStartDate(d => new Date(d.getTime() - 7 * 86400000))} style={{ padding: '4px 8px' }}>&lt;</button>
                <span style={{ fontWeight: 'bold' }}>
                  {weekStartDate.toLocaleDateString()} - {new Date(weekStartDate.getTime() + 4 * 86400000).toLocaleDateString()}
                </span>
                <button onClick={() => setWeekStartDate(d => new Date(d.getTime() + 7 * 86400000))} style={{ padding: '4px 8px' }}>&gt;</button>
              </div>

              <div style={{ fontSize: '12px', color: '#666' }}>
                Click • Drag • Resize
              </div>
            </div>
            {renderTimeGrid()}
          </div>

          {/* Right: Booking Form */}
          <div style={{ backgroundColor: '#f9f9f9', padding: '24px', borderRadius: '12px', height: 'fit-content' }}>
            <h3 style={{ marginTop: 0 }}>Confirmation</h3>

            <div style={{ marginBottom: '24px' }}>
              <label style={{ display: 'block', fontSize: '12px', fontWeight: 'bold', color: '#666', marginBottom: '4px' }}>DURATION</label>
              <input
                type="range"
                min="15"
                max="240"
                step="15"
                value={bookingDuration}
                onChange={(e) => setBookingDuration(parseInt(e.target.value))}
                style={{ width: '100%' }}
              />
              <div style={{ textAlign: 'right', fontWeight: 'bold' }}>{bookingDuration} min</div>
            </div>

            {bookingStartTime ? (
              <>
                <div style={{ marginBottom: '16px', padding: '12px', backgroundColor: 'white', borderRadius: '8px', borderLeft: '4px solid #4285f4' }}>
                  <div style={{ fontWeight: 'bold', fontSize: '18px' }}>
                    {bookingStartTime.toLocaleDateString(undefined, { weekday: 'long', month: 'short', day: 'numeric' })}
                  </div>
                  <div style={{ fontSize: '16px', marginTop: '4px' }}>
                    {bookingStartTime.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })} - {new Date(bookingStartTime.getTime() + bookingDuration * 60000).toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}
                  </div>
                  {!isRangeAvailable(bookingStartTime, bookingDuration, availableSlotsSet) && (
                    <div style={{ color: 'red', marginTop: '8px', fontSize: '12px', fontWeight: 'bold' }}>
                      ⚠️ Selection overlaps unavailable time
                    </div>
                  )}
                </div>

                <div style={{ marginBottom: '16px' }}>
                  <label style={{ display: 'block', marginBottom: '4px', fontWeight: 'bold', fontSize: '14px' }}>Name</label>
                  <input
                    type="text"
                    value={bookerName}
                    onChange={(e) => setBookerName(e.target.value)}
                    style={{ width: '100%', padding: '8px', borderRadius: '4px', border: '1px solid #ccc' }}
                    placeholder="Your Name"
                  />
                </div>

                <div style={{ marginBottom: '16px' }}>
                  <label style={{ display: 'block', marginBottom: '4px', fontWeight: 'bold', fontSize: '14px' }}>Email</label>
                  <input
                    type="email"
                    value={bookerEmail}
                    onChange={(e) => setBookerEmail(e.target.value)}
                    style={{ width: '100%', padding: '8px', borderRadius: '4px', border: '1px solid #ccc' }}
                    placeholder="your@email.com"
                  />
                </div>

                <div style={{ marginBottom: '20px' }}>
                  <label style={{ display: 'block', marginBottom: '4px', fontWeight: 'bold', fontSize: '14px' }}>Notes</label>
                  <textarea
                    value={notes}
                    onChange={(e) => setNotes(e.target.value)}
                    rows={2}
                    style={{ width: '100%', padding: '8px', borderRadius: '4px', border: '1px solid #ccc' }}
                  />
                </div>

                <button
                  onClick={handleBooking}
                  disabled={isBooking || !bookingStartTime || !bookerName || !bookerEmail || !isRangeAvailable(bookingStartTime, bookingDuration, availableSlotsSet)}
                  style={{
                    width: '100%',
                    padding: '12px',
                    backgroundColor: isBooking || !isRangeAvailable(bookingStartTime, bookingDuration, availableSlotsSet) ? '#ccc' : '#4285f4',
                    color: 'white',
                    border: 'none',
                    borderRadius: '8px',
                    fontWeight: 'bold',
                    cursor: 'pointer'
                  }}
                >
                  {isBooking ? 'Booking...' : 'Confirm Booking'}
                </button>
              </>
            ) : (
              <div style={{ color: '#666', fontStyle: 'italic', textAlign: 'center', padding: '20px' }}>
                Select a green time slot on the calendar to start booking.
              </div>
            )}
          </div>
        </div>
      ) : (
        <div style={{ textAlign: 'center', padding: '40px', color: '#666' }}>Please select a booking category above.</div>
      )}
    </div>
  );
}
