import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';

class TimelineEventList extends StatelessWidget {
  final List<Event> events;
  final Color Function(String) getContextColor;
  final Function(Event)? onEventTap;

  const TimelineEventList({
    super.key,
    required this.events,
    required this.getContextColor,
    this.onEventTap,
  });

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Center(
        child: Text(
          'No events on this day',
          style: TextStyle(
            color: Colors.grey[600],
            fontSize: 16,
          ),
        ),
      );
    }

    // Sort events by start time
    final sortedEvents = List<Event>.from(events)
      ..sort((a, b) => a.startTime.compareTo(b.startTime));

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: sortedEvents.length,
      itemBuilder: (context, index) {
        final event = sortedEvents[index];
        final isFirst = index == 0;
        final isLast = index == sortedEvents.length - 1;
        final nextEvent = index < sortedEvents.length - 1 
            ? sortedEvents[index + 1] 
            : null;
        
        return _TimelineEventItem(
          event: event,
          nextEvent: nextEvent,
          isFirst: isFirst,
          isLast: isLast,
          getContextColor: getContextColor,
          onTap: onEventTap != null ? () => onEventTap!(event) : null,
        );
      },
    );
  }
}

class _TimelineEventItem extends StatelessWidget {
  final Event event;
  final Event? nextEvent;
  final bool isFirst;
  final bool isLast;
  final Color Function(String) getContextColor;
  final VoidCallback? onTap;

  const _TimelineEventItem({
    required this.event,
    this.nextEvent,
    required this.isFirst,
    required this.isLast,
    required this.getContextColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = getContextColor(event.contextId);
    final startTime = event.startTime;
    final endTime = event.endTime;
    
    // Calculate duration in hours
    final duration = endTime.difference(startTime);
    final hours = duration.inHours;
    final minutes = duration.inMinutes % 60;
    
    // Format time
    final timeFormat = DateFormat('h:mm a');
    final startTimeStr = timeFormat.format(startTime);
    final endTimeStr = timeFormat.format(endTime);
    
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Timeline indicator
              SizedBox(
                width: 60,
                child: Column(
                  children: [
                    // Time label
                    Text(
                      startTimeStr,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Timeline line
                    Expanded(
                      child: Column(
                        children: [
                          // Dot
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 2,
                              ),
                            ),
                          ),
                          // Line
                          if (!isLast)
                            Expanded(
                              child: Container(
                                width: 2,
                                color: color.withOpacity(0.3),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            
            const SizedBox(width: 12),
            
            // Event content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Event title
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  
                  const SizedBox(height: 4),
                  
                  // Time range
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$startTimeStr - $endTimeStr',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                      if (hours > 0 || minutes > 0) ...[
                        Text(
                          ' • ${hours > 0 ? '${hours}h ' : ''}${minutes > 0 ? '${minutes}m' : ''}',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                  
                  // Context name
                  if (event.context != null) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        event.context!.name,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                  
                  // Booker info (if it's a booking)
                  if (event.bookerName != null) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.person,
                          size: 14,
                          color: Colors.grey[600],
                        ),
                        const SizedBox(width: 4),
                        Text(
                          event.bookerName!,
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                  
                  // Notes
                  if (event.notes != null && event.notes!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      event.notes!,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey[700],
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  }
}

