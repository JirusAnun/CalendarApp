import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/event.dart';

class YearCalendarView extends StatelessWidget {
  final DateTime selectedDay;
  final DateTime focusedYear;
  final Map<DateTime, List<Event>> eventsByDate;
  final Color Function(String) getContextColor;
  final Function(DateTime) onDateChanged;
  final Function(DateTime) onYearChanged;

  const YearCalendarView({
    super.key,
    required this.selectedDay,
    required this.focusedYear,
    required this.eventsByDate,
    required this.getContextColor,
    required this.onDateChanged,
    required this.onYearChanged,
  });

  @override
  Widget build(BuildContext context) {
    final months = List.generate(12, (i) => DateTime(focusedYear.year, i + 1, 1));

    return Column(
      children: [
        // Year header with navigation
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: () {
                  onYearChanged(DateTime(focusedYear.year - 1, 1, 1));
                },
              ),
              Text(
                '${focusedYear.year}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w600,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: () {
                  onYearChanged(DateTime(focusedYear.year + 1, 1, 1));
                },
              ),
            ],
          ),
        ),
        const Divider(),
        // Year grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              childAspectRatio: 0.7, // Taller boxes to fit content
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
            ),
            itemCount: 12,
            itemBuilder: (context, index) {
              final month = months[index];
              return _MonthMiniCalendar(
                month: month,
                selectedDay: selectedDay,
                eventsByDate: eventsByDate,
                getContextColor: getContextColor,
                onDaySelected: (day) {
                  onDateChanged(day);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MonthMiniCalendar extends StatelessWidget {
  final DateTime month;
  final DateTime selectedDay;
  final Map<DateTime, List<Event>> eventsByDate;
  final Color Function(String) getContextColor;
  final Function(DateTime) onDaySelected;

  const _MonthMiniCalendar({
    required this.month,
    required this.selectedDay,
    required this.eventsByDate,
    required this.getContextColor,
    required this.onDaySelected,
  });

  @override
  Widget build(BuildContext context) {
    final firstDayOfMonth = DateTime(month.year, month.month, 1);
    final lastDayOfMonth = DateTime(month.year, month.month + 1, 0);
    final firstDayOfWeek = (firstDayOfMonth.weekday - 1) % 7;
    final firstDisplayDay = firstDayOfMonth.subtract(Duration(days: firstDayOfWeek));

    final weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          // Month header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            // Removed background decoration
            child: Text(
              DateFormat('MMMM').format(month),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Weekday headers
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: weekdays.map((day) {
                return Expanded(
                  child: Center(
                    child: Text(
                      day,
                      style: TextStyle(
                        fontSize: 9, // Reduced font size
                        fontWeight: FontWeight.w500,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          // Calendar grid
          Expanded(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(2), // Reduced padding
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1,
                mainAxisSpacing: 2,
                crossAxisSpacing: 2,
              ),
              itemCount: 42,
              itemBuilder: (context, index) {
                final currentDay = firstDisplayDay.add(Duration(days: index));
                final isCurrentMonth = currentDay.month == month.month;
                final isToday = _isToday(currentDay);
                final isSelected = _isSameDay(currentDay, selectedDay);

                final date = DateTime(currentDay.year, currentDay.month, currentDay.day);
                final dayEvents = eventsByDate[date] ?? [];

                return InkWell(
                  onTap: () => onDaySelected(currentDay),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary.withOpacity(0.1)
                          : null,
                      shape: BoxShape.circle,
                      border: isToday && !isSelected
                          ? Border.all(
                              color: Theme.of(context).colorScheme.primary,
                              width: 1.5,
                            )
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${currentDay.day}',
                          style: TextStyle(
                            fontSize: 9, // Reduced font size
                            fontWeight: isToday || isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                            color: isCurrentMonth
                                ? (isToday || isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.black87)
                                : Colors.grey[300], // Lighter grey for non-month days
                          ),
                        ),
                        if (dayEvents.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 1), // Reduced margin
                            width: 3, // Reduced size
                            height: 3, // Reduced size
                            decoration: BoxDecoration(
                              color: getContextColor(dayEvents.first.contextId).withOpacity(0.7),
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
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

