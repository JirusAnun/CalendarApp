import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';
import '../screens/event_details/event_detail_screen.dart';
import 'add_event_modal.dart';

class DayCalendarView extends StatefulWidget {
  final DateTime selectedDay;
  final List<Event> events;
  final Color Function(String) getContextColor;
  final Function(DateTime) onDateChanged;
  final VoidCallback? onEventsChanged;

  const DayCalendarView({
    super.key,
    required this.selectedDay,
    required this.events,
    required this.getContextColor,
    required this.onDateChanged,
    this.onEventsChanged,
  });

  @override
  State<DayCalendarView> createState() => _DayCalendarViewState();
}

class _DayCalendarViewState extends State<DayCalendarView> {
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    final offset = _calculateScrollOffset();
    _scrollController = ScrollController(initialScrollOffset: offset);
  }

  double _calculateScrollOffset() {
    final now = DateTime.now();
    final currentHour = now.hour;
    // Scroll to current time minus 1 hour context
    return (currentHour - 1).clamp(0, 23) * 60.0;
  }

  @override
  void didUpdateWidget(DayCalendarView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDay != widget.selectedDay) {
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_calculateScrollOffset());
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Filter events for the selected day
    final dayEvents = widget.events.where((event) {
      final eventDate = DateTime(
        event.startTime.year,
        event.startTime.month,
        event.startTime.day,
      );
      final selectedDate = DateTime(
        widget.selectedDay.year,
        widget.selectedDay.month,
        widget.selectedDay.day,
      );
      return eventDate == selectedDate;
    }).toList();

    return Column(
      children: [
        // Date header with navigation
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  widget.onDateChanged(widget.selectedDay.subtract(const Duration(days: 1)));
                },
              ),
              Column(
                children: [
                  Text(
                    DateFormat('EEEE').format(widget.selectedDay),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    DateFormat('MMMM d, yyyy').format(widget.selectedDay),
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  widget.onDateChanged(widget.selectedDay.add(const Duration(days: 1)));
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Timeline view
        Expanded(
          child: SingleChildScrollView(
            controller: _scrollController,
            child: SizedBox(
              height: 1440.0, // 24 hours * 60px
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Time column
                  SizedBox(
                    width: 60,
                    child: Stack(
                      children: List.generate(24, (hour) {
                        return Positioned(
                          top: hour * 60.0,
                          left: 0,
                          right: 8,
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
                  // Events area
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onTapUp: (details) => _handleTap(context, details),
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
                          // Events
                          ...dayEvents.map((event) {
                            return _DayTimeGridEventHelper(
                              event: event,
                              day: widget.selectedDay,
                              hourHeight: 60.0,
                              getContextColor: widget.getContextColor,
                              onEventsChanged: widget.onEventsChanged,
                            );
                          }),
                        ],
                      ),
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

  Future<void> _handleTap(BuildContext context, TapUpDetails details) async {
    final dy = details.localPosition.dy;
    final hour = dy / 60.0;
    
    final int h = hour.floor().clamp(0, 23);
    final int m = ((hour - h) * 60).round();
    final int snappedM = (m / 15).round() * 15;
    
    final time = DateTime(
      widget.selectedDay.year,
      widget.selectedDay.month,
      widget.selectedDay.day,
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
      widget.onEventsChanged?.call();
    }
  }
}

class _DayTimeGridEventHelper extends StatelessWidget {
  final Event event;
  final DateTime day;
  final double hourHeight;
  final Color Function(String) getContextColor;
  final VoidCallback? onEventsChanged;

  const _DayTimeGridEventHelper({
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

    // Calculate position
    final dayStart = DateTime(day.year, day.month, day.day, 0, 0);
    final minutesFromStart = startTime.difference(dayStart).inMinutes;
    final duration = endTime.difference(startTime).inMinutes;

    final top = minutesFromStart * (hourHeight / 60);
    final height = duration * (hourHeight / 60);

    // Determine layout mode based on height
    final bool isSmall = height < 50;
    final bool isTiny = height < 30;

    return Positioned(
      top: top,
      left: 4,
      right: 4,
      height: height.clamp(20.0, double.infinity), // Minimum visual height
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
          padding: EdgeInsets.symmetric(
            horizontal: 8, 
            vertical: isSmall ? 2 : 8
          ),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            border: Border(
              left: BorderSide(color: color, width: 4),
            ),
            borderRadius: BorderRadius.circular(4),
          ),
          clipBehavior: Clip.hardEdge, // Clip content that overflows
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Title and Time Row
                Row(
                  children: [
                    if (!isTiny) ...[
                      Text(
                        DateFormat('h:mm a').format(startTime),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                      child: Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 12, // Slightly smaller
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                // Details (only if enough space)
                if (!isSmall) ...[
                  const SizedBox(height: 2),
                  if (event.context != null)
                    Text(
                      event.context!.name,
                      style: TextStyle(
                        fontSize: 10,
                        color: color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if (event.bookerName != null)
                    Text(
                      'Booked by: ${event.bookerName}',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.grey[700],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

