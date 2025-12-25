import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../screens/event_details/event_detail_screen.dart';
import 'add_event_modal.dart';

class WeekCalendarView extends StatelessWidget {
  final DateTime selectedDay;
  final List<Event> events;
  final Color Function(String) getContextColor;
  final Function(DateTime) onDateChanged;
  final VoidCallback? onEventsChanged;

  const WeekCalendarView({
    super.key,
    required this.selectedDay,
    required this.events,
    required this.getContextColor,
    required this.onDateChanged,
    this.onEventsChanged,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate week start (Monday)
    final weekStart = selectedDay.subtract(
      Duration(days: (selectedDay.weekday - 1) % 7),
    );
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));

    // Get events for the week
    final weekEvents = <DateTime, List<Event>>{};
    for (final day in weekDays) {
      final dayEvents = events.where((event) {
        final eventDate = DateTime(
          event.startTime.year,
          event.startTime.month,
          event.startTime.day,
        );
        final dayDate = DateTime(day.year, day.month, day.day);
        return eventDate == dayDate;
      }).toList();
      dayEvents.sort((a, b) => a.startTime.compareTo(b.startTime));
      weekEvents[day] = dayEvents;
    }

    return Column(
      children: [
        // Week header with navigation
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  onDateChanged(selectedDay.subtract(const Duration(days: 7)));
                },
              ),
              Text(
                '${DateFormat('MMM d').format(weekDays.first)} - ${DateFormat('MMM d, yyyy').format(weekDays.last)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  onDateChanged(selectedDay.add(const Duration(days: 7)));
                },
              ),
            ],
          ),
        ),
        const Divider(),
        
        // Header Row (Days)
        Row(
          children: [
            const SizedBox(width: 60), // Space for time column
            const VerticalDivider(width: 1),
            ...weekDays.map((day) {
              final isToday = _isToday(day);
              final isSelected = _isSameDay(day, selectedDay);
              
              return Expanded(
                child: InkWell(
                  onTap: () => onDateChanged(day),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                          : null,
                      border: isToday
                          ? Border(
                              bottom: BorderSide(
                                color: Theme.of(context).colorScheme.primary,
                                width: 2,
                              ),
                            )
                          : null,
                    ),
                    child: Column(
                      children: [
                        Text(
                          DateFormat('EEE').format(day),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: isToday
                                ? Theme.of(context).colorScheme.primary
                                : Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isToday
                                ? Theme.of(context).colorScheme.primary
                                : (isSelected
                                    ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
                                    : null),
                            border: isSelected && !isToday
                                ? Border.all(
                                    color: Theme.of(context).colorScheme.primary,
                                    width: 2,
                                  )
                                : null,
                          ),
                          child: Center(
                            child: Text(
                              '${day.day}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isToday || isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                color: isToday
                                    ? Colors.white
                                    : (isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.black87),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ],
        ),
        const Divider(height: 1),
        
        // Scrollable Grid
        Expanded(
          child: SingleChildScrollView(
            child: SizedBox(
              height: 1440.0, // Fixed height for 24 hours (60px per hour seems reliable if we use Stack)
              // Actually dynamic calculation: 24 * 60 = 1440 points might be too tall. 
              // Let's use 60px height per hour -> 24 * 60 = 1440.
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time Column
                  SizedBox(
                    width: 60,
                    child: Stack(
                      children: List.generate(24, (hour) {
                        return Positioned(
                          top: hour * 60.0,
                          left: 0,
                          right: 8, // Padding right
                          height: 60,
                          child: Text(
                            '${hour.toString().padLeft(2, '0')}:00',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey[600],
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const VerticalDivider(width: 1),
                  
                  // Days Columns
                  Expanded(
                    child: Stack(
                      children: [
                        // Background Grid Lines
                        ...List.generate(24, (hour) {
                          return Positioned(
                            top: hour * 60.0,
                            left: 0,
                            right: 0,
                            child: Divider(
                              height: 1,
                              color: Colors.grey[200],
                            ),
                          );
                        }),
                        
                        // Event Columns
                        Row(
                          children: weekDays.map((day) {
                            final dayEvents = weekEvents[day] ?? [];
                            return Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTapUp: (details) => _handleTap(context, day, details),
                                child: Stack(
                                  children: dayEvents.map((event) {
                                    return _WeekEventItem(
                                      event: event,
                                      day: day,
                                      hourHeight: 60.0,
                                      getContextColor: getContextColor,
                                      onEventsChanged: onEventsChanged,
                                    );
                                  }).toList(),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleTap(BuildContext context, DateTime day, TapUpDetails details) async {
    final dy = details.localPosition.dy;
    final hour = dy / 60.0;
    
    final int h = hour.floor().clamp(0, 23);
    final int m = ((hour - h) * 60).round();
    final int snappedM = (m / 15).round() * 15;
    
    final time = DateTime(
      day.year,
      day.month,
      day.day,
      h,
      0,
    ).add(Duration(minutes: snappedM));
    
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => AddEventModal(
        initialDate: time,
      ),
    );
    
    if (result == true) {
      onEventsChanged?.call();
    }
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }
}

class _WeekEventItem extends StatelessWidget {
  final Event event;
  final DateTime day;
  final double hourHeight;
  final Color Function(String) getContextColor;
  final VoidCallback? onEventsChanged;

  const _WeekEventItem({
    required this.event,
    required this.day,
    required this.hourHeight,
    required this.getContextColor,
    this.onEventsChanged,
  });

  @override
  Widget build(BuildContext context) {
    final color = getContextColor(event.contextId);
    final startTime = event.startTime;
    final endTime = event.endTime;

    // Calculate position and height
    final dayStart = DateTime(day.year, day.month, day.day, 0, 0);
    final minutesFromStart = startTime.difference(dayStart).inMinutes;
    final duration = endTime.difference(startTime).inMinutes;

    // Position: minutes * (hourHeight / 60)
    final top = minutesFromStart * (hourHeight / 60);
    final height = duration * (hourHeight / 60);

    return Positioned(
      top: top,
      left: 1,
      right: 1,
      height: height.clamp(20.0, double.infinity),
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => EventDetailScreen(
                event: event,
                getContextColor: getContextColor,
              ),
            ),
          );
          if (result == true) {
            onEventsChanged?.call();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            border: Border(
              left: BorderSide(color: color, width: 3),
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('h:mm a').format(startTime),
                style: TextStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
              if (height > 30)
                Flexible(
                  child: Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

