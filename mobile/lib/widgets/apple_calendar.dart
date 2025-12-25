import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';

class AppleCalendar extends StatefulWidget {
  final DateTime focusedMonth;
  final DateTime selectedDay;
  final Function(DateTime) onDaySelected;
  final Function(DateTime) onMonthChanged;
  final Map<DateTime, List<Event>> eventsByDate;
  final Color Function(String) getContextColor;

  const AppleCalendar({
    super.key,
    required this.focusedMonth,
    required this.selectedDay,
    required this.onDaySelected,
    required this.onMonthChanged,
    required this.eventsByDate,
    required this.getContextColor,
  });

  @override
  State<AppleCalendar> createState() => _AppleCalendarState();
}

class _AppleCalendarState extends State<AppleCalendar> {
  late PageController _pageController;
  // Use a large enough number to allow scrolling back/forth
  static const int _initialPage = 1200; 

  @override
  void initState() {
    super.initState();
    _firstFocusedMonth = widget.focusedMonth;
    _pageController = PageController(initialPage: _initialPage);
  }

  @override
  @override
  void didUpdateWidget(AppleCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // Defer the sync to the next frame to avoid layout collisions during tab switches
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pageController.hasClients) return;

      // Use current page to calculate what month we are on
      final currentPage = _pageController.page ?? _initialPage.toDouble();
      final currentMonth = _getMonthForIndex(currentPage.round());
      
      // Only animate if the external widget.focusedMonth is DIFFERENT from what we are showing
      if (widget.focusedMonth.year != currentMonth.year || widget.focusedMonth.month != currentMonth.month) {
        
        // Calculate index for the new focusedMonth relative to the START month
        final diff = (widget.focusedMonth.year - _firstFocusedMonth.year) * 12 + 
                     (widget.focusedMonth.month - _firstFocusedMonth.month);
        final targetPage = _initialPage + diff;
        
        if ((targetPage - currentPage).abs() > 1) {
           _pageController.jumpToPage(targetPage);
        } else {
           _pageController.animateToPage(
             targetPage, 
             duration: const Duration(milliseconds: 300), 
             curve: Curves.easeInOut
           );
        }
      }
    });
  }
  
  // Helper to calculate month for a page index
  DateTime _getMonthForIndex(int index) {
    // We assume _initialPage corresponds to widget.focusedMonth *at the time of initState*? 
    // No, better to pick a fixed epoch, but that's complex.
    // Let's stick to: _initialPage is the month we started with.
    // We need to persist that reference.
    return DateTime(
      _firstFocusedMonth.year, 
      _firstFocusedMonth.month + (index - _initialPage),
      1
    );
  }

  late DateTime _firstFocusedMonth;



  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Column(
      children: [
        // Month header with navigation
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_up),
                onPressed: () {
                  _pageController.previousPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),
              Text(
                DateFormat('MMMM yyyy').format(widget.focusedMonth),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.keyboard_arrow_down),
                onPressed: () {
                  _pageController.nextPage(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                  );
                },
              ),
            ],
          ),
        ),
        
        // Weekday headers
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: weekdays.map((day) {
              return Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      day,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        
        const Divider(height: 1),
        
        // Scrollable Calendar Grid
        Expanded(
          child: PageView.builder(
            scrollDirection: Axis.vertical,
            pageSnapping: false, // Allow free scrolling
            controller: _pageController,
            onPageChanged: (index) {
              final newMonth = _getMonthForIndex(index);
              widget.onMonthChanged(newMonth);
            },
            itemBuilder: (context, index) {
              final month = _getMonthForIndex(index);
              return _MonthGrid(
                month: month,
                selectedDay: widget.selectedDay,
                eventsByDate: widget.eventsByDate,
                getContextColor: widget.getContextColor,
                onDaySelected: widget.onDaySelected,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthGrid extends StatelessWidget {
  final DateTime month;
  final DateTime selectedDay;
  final Map<DateTime, List<Event>> eventsByDate;
  final Color Function(String) getContextColor;
  final Function(DateTime) onDaySelected;

  const _MonthGrid({
    required this.month,
    required this.selectedDay,
    required this.eventsByDate,
    required this.getContextColor,
    required this.onDaySelected,
  });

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

  List<Event> _getEventsForDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return eventsByDate[date] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);
    final firstDayOfWeek = (firstDayOfMonth.weekday - 1) % 7; 
    final firstDisplayDay = firstDayOfMonth.subtract(Duration(days: firstDayOfWeek));
    final totalCells = 42;

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
        mainAxisSpacing: 4,
        crossAxisSpacing: 4,
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        final currentDay = firstDisplayDay.add(Duration(days: index));
        final isCurrentMonth = currentDay.month == month.month;
        final isToday = _isToday(currentDay);
        final isSelected = _isSameDay(currentDay, selectedDay);
        
        final dayEvents = _getEventsForDay(currentDay);
        
        return _CalendarDayCell(
          day: currentDay,
          isCurrentMonth: isCurrentMonth,
          isToday: isToday,
          isSelected: isSelected,
          events: dayEvents,
          getContextColor: getContextColor,
          onTap: () => onDaySelected(currentDay),
        );
      },
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final DateTime day;
  final bool isCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final List<Event> events;
  final Color Function(String) getContextColor;
  final VoidCallback onTap;

  const _CalendarDayCell({
    required this.day,
    required this.isCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.events,
    required this.getContextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // If not current month, render an empty container to maintain grid layout
    // but hide the content to prevent visual duplication with the adjacent month view.
    if (!isCurrentMonth) {
      return Container(
        decoration: BoxDecoration(
          border: isToday && !isSelected
            ? Border.all(
                color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
                width: 1.5,
              )
            : null, // Optional: Keep today border even if outside month? No, usually not.
        ),
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: isSelected 
              ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
              : null,
          border: isToday && !isSelected
            ? Border.all(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              )
            : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Day number
            Padding(
              padding: const EdgeInsets.only(left: 4, top: 4),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected 
                      ? FontWeight.w600 
                      : FontWeight.w400,
                  color: isSelected || isToday
                          ? Theme.of(context).colorScheme.primary
                          : Colors.black87,
                ),
              ),
            ),
            
            // Events
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: events.isEmpty
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ...events.take(3).map((event) {
                            final color = getContextColor(event.contextId);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 2),
                              height: 4,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            );
                          }),
                          if (events.length > 3)
                            Container(
                              margin: const EdgeInsets.only(bottom: 2),
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey[400],
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

