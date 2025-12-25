import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../models/event.dart';
import '../../models/booking_link.dart';
import '../../widgets/apple_calendar.dart';
import '../../widgets/timeline_event_list.dart';
import '../../widgets/day_calendar_view.dart';
import '../../widgets/week_calendar_view.dart';
import '../../widgets/year_calendar_view.dart';
import '../../widgets/year_calendar_view.dart';
import '../pending_bookings/pending_bookings_screen.dart';
import '../../widgets/add_event_modal.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _focusedMonth = DateTime.now();
  DateTime _focusedYear = DateTime.now();
  DateTime _selectedDay = DateTime.now();
  List<Event> _events = [];
  Map<DateTime, List<Event>> _eventsByDate = {};
  int _pendingCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _loadEventsForCurrentView();
      }
    });
    _loadEvents();
    _checkPendingBookings();
  }

  Future<void> _checkPendingBookings() async {
    try {
      final apiService = context.read<ApiService>();
      final pendingEvents = await apiService.getPendingEvents();
      if (mounted) {
        setState(() {
          _pendingCount = pendingEvents.length;
        });
      }
    } catch (e) {
      debugPrint('Error checking pending bookings: $e');
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadEvents() async {
    await _loadEventsForCurrentView();
  }

  // Cache to track which months have been loaded
  final Set<String> _loadedMonths = {};

  Future<void> _loadEventsForCurrentView() async {
    // Also check pending bookings whenever we refresh views
    _checkPendingBookings();

    try {
      final apiService = context.read<ApiService>();
      final authService = context.read<AuthService>();
      final userId = authService.user?.id;

      if (userId == null) return;

      // Don't clear screen (set isLoading = true) to preserve state and scroll position
      // only set it if we have no events initially to show *something*
      if (_events.isEmpty) {
        setState(() => _isLoading = true);
      }
      
      DateTime startDate;
      DateTime endDate;
      bool useCache = false;
      String monthKey = '';

      // Load events based on current view
      switch (_tabController.index) {
        case 0: // Day
          startDate = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
          endDate = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day, 23, 59, 59, 999);
          break;
        case 1: // Week
          final current = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
          final weekStart = current.subtract(
            Duration(days: (current.weekday - 1) % 7),
          );
          startDate = weekStart;
          endDate = weekStart.add(const Duration(days: 6, hours: 23, minutes: 59, seconds: 59));
          break;
        case 2: // Month
          startDate = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
          endDate = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0, 23, 59, 59, 999);
          
          monthKey = '${_focusedMonth.year}-${_focusedMonth.month}';
          if (_loadedMonths.contains(monthKey)) {
             useCache = true;
          }
          break;
        case 3: // Year
          startDate = DateTime(_focusedYear.year, 1, 1);
          endDate = DateTime(_focusedYear.year, 12, 31, 23, 59, 59, 999);
          break;
        default:
          startDate = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
          endDate = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0, 23, 59, 59, 999);
      }

      // If we are in Month view and already loaded this month, skip fetch
      if (useCache) {
        setState(() => _isLoading = false);
        return;
      }

      final events = await apiService.getEvents(
        startDate: startDate.toIso8601String(),
        endDate: endDate.toIso8601String(),
      );

      // Create a new map from current state to preserve existing data
      final eventsByDate = Map<DateTime, List<Event>>.from(_eventsByDate);
      
      // Merge new events into the map
      for (final event in events) {
        final date = DateTime(event.startTime.year, event.startTime.month, event.startTime.day);
        
        // Remove existing event with same ID if any (to update it)
        if (eventsByDate.containsKey(date)) {
          eventsByDate[date]!.removeWhere((e) => e.id == event.id);
          eventsByDate[date]!.add(event);
        } else {
          eventsByDate[date] = [event];
        }
      }

      if (monthKey.isNotEmpty) {
        _loadedMonths.add(monthKey);
      }

      setState(() {
        // For _events list (used by Day/Week views), we might want to just replace it 
        // if we are in Day/Week view, OR keep it cumulative. 
        // Given Day/Week views filter by logic anyway, cumulative is fine, 
        // but let's be careful about memory. 
        // For now, let's just append or replace. 
        // Actually, Day/Week view widgets take `_events` list. 
        // We probably should filter `_events` list to match the view if we want to be clean,
        // or just let them filter.
        // Let's replace _events with the latest fetch for cleaner Day/Week logic,
        // BUT keep _eventsByDate cumulative for Month view scrolling.
        
        _events = events; // This only contains the fetched range. 
                          // If we switch back to Day view, it will re-fetch Day range and update this.
                          
        _eventsByDate = eventsByDate;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading events: ${e.toString()}')),
        );
      }
    }
  }

  List<Event> _getEventsForDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    return _eventsByDate[date] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: _showBookingLink,
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                onPressed: () async {
                  // Navigate to Pending Bookings Screen
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => PendingBookingsScreen(),
                    ),
                  );
                  // Refresh count when returning
                  _checkPendingBookings();
                  // Also refresh events as approvals might have moved them to the calendar
                  _loadEventsForCurrentView();
                },
              ),
              if (_pendingCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 12,
                      minHeight: 12,
                    ),
                    child: Text(
                      '$_pendingCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Day'),
            Tab(text: 'Week'),
            Tab(text: 'Month'),
            Tab(text: 'Year'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Day View
                DayCalendarView(
                  selectedDay: _selectedDay,
                  events: _events,
                  getContextColor: _getContextColor,
                  onDateChanged: (day) {
                    setState(() {
                      _selectedDay = day;
                    });
                    _loadEventsForCurrentView();
                  },
                  onEventsChanged: _loadEventsForCurrentView,
                ),
                // Week View
                WeekCalendarView(
                  selectedDay: _selectedDay,
                  events: _events,
                  getContextColor: _getContextColor,
                  onDateChanged: (day) {
                    final currentWeekStart = _selectedDay.subtract(
                      Duration(days: (_selectedDay.weekday - 1) % 7),
                    );
                    final newWeekStart = day.subtract(
                      Duration(days: (day.weekday - 1) % 7),
                    );
                    
                    setState(() {
                      _selectedDay = day;
                    });
                    
                    // Only reload if the week changed
                    if (currentWeekStart != newWeekStart) {
                      _loadEventsForCurrentView();
                    }
                  },
                  onEventsChanged: _loadEventsForCurrentView,
                ),
                // Month View
                Column(
                  children: [
                    Expanded(
                      child: AppleCalendar(
                        focusedMonth: _focusedMonth,
                        selectedDay: _selectedDay,
                        onDaySelected: (day) {
                          final prevMonth = _focusedMonth.month;
                          final prevYear = _focusedMonth.year;
                          
                          setState(() {
                            _selectedDay = day;
                            // Update focused month if needed
                            if (day.month != _focusedMonth.month || day.year != _focusedMonth.year) {
                              _focusedMonth = DateTime(day.year, day.month, 1);
                            }
                          });
                          
                          // Only reload if the month changed
                          if (day.month != prevMonth || day.year != prevYear) {
                            _loadEventsForCurrentView();
                          }
                        },
                        onMonthChanged: (month) {
                          setState(() {
                            _focusedMonth = month;
                          });
                          _loadEventsForCurrentView();
                        },
                        eventsByDate: _eventsByDate,
                        getContextColor: _getContextColor,
                      ),
                    ),
                    // Timeline event list for selected day
                    Container(
                      height: 250,
                      decoration: BoxDecoration(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, -2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _formatSelectedDayTitle(),
                                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (_getEventsForDay(_selectedDay).isNotEmpty)
                                  Text(
                                    '${_getEventsForDay(_selectedDay).length}',
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: TimelineEventList(
                              events: _getEventsForDay(_selectedDay),
                              getContextColor: _getContextColor,
                              onEventTap: (event) {
                                // Navigate to event detail
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                // Year View
                YearCalendarView(
                  selectedDay: _selectedDay,
                  focusedYear: _focusedYear,
                  eventsByDate: _eventsByDate,
                  getContextColor: _getContextColor,
                  onDateChanged: (day) {
                    // Year view shows grid for focusedYear. 
                    // If we select a day in the same year, no reload needed.
                    final prevYear = _focusedYear.year;
                    
                    setState(() {
                      _selectedDay = day;
                      _focusedMonth = DateTime(day.year, day.month, 1);
                    });
                    
                    // Switch to Month View (index 2)
                    _tabController.animateTo(2);
                    
                    if (day.year != prevYear) {
                      _loadEventsForCurrentView();
                    }
                  },
                  onYearChanged: (year) {
                    setState(() {
                      _focusedYear = year;
                    });
                    _loadEventsForCurrentView();
                  },
                ),
              ],
            ),
    );
  }
  
  String _formatSelectedDayTitle() {
    final now = DateTime.now();
    final selectedDate = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day);
    final todayDate = DateTime(now.year, now.month, now.day);
    
    if (selectedDate == todayDate) {
      return 'Today\'s Events';
    }
    
    // Check if it's tomorrow
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    if (selectedDate == tomorrow) {
      return 'Tomorrow\'s Events';
    }
    
    // Check if it's yesterday
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    if (selectedDate == yesterday) {
      return 'Yesterday\'s Events';
    }
    
    // Format as date
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[_selectedDay.month - 1]} ${_selectedDay.day}, ${_selectedDay.year}';
  }
  


  Color _getContextColor(String contextId) {
    final hash = contextId.hashCode;
    return Color.fromRGBO(
      (hash & 0xFF0000) >> 16,
      (hash & 0x00FF00) >> 8,
      hash & 0x0000FF,
      1.0,
    );
  }

  Future<void> _showBookingLink() async {
    try {
      final apiService = context.read<ApiService>();
      
      // Sync booking link with all enabled contexts first
      try {
        await apiService.syncBookingLinkWithContexts();
      } catch (e) {
        debugPrint('Warning: Failed to sync booking link: $e');
      }
      
      final bookingLinks = await apiService.getBookingLinks();
      
      if (bookingLinks.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No booking link found. One will be created automatically.'),
            ),
          );
        }
        return;
      }

      // Use the first (default) booking link
      final bookingLink = bookingLinks.first;
      final url = 'http://localhost:3000/book/${bookingLink.slug}';

      if (mounted) {
        showModalBottomSheet(
          context: context,
          builder: (context) => Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Your Booking Link',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    url,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(ClipboardData(text: url));
                          if (mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Link copied to clipboard!')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy Link'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final uri = Uri.parse(url);
                          if (await canLaunchUrl(uri)) {
                            await launchUrl(uri, mode: LaunchMode.externalApplication);
                          }
                        },
                        icon: const Icon(Icons.open_in_new),
                        label: const Text('Open'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Share this link with others so they can book time with you.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading booking link: ${e.toString()}')),
        );
      }
    }
  }

}

