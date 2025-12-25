import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../models/booking_link.dart';
import '../../models/context.dart';

class BookingLinksScreen extends StatefulWidget {
  const BookingLinksScreen({super.key});

  @override
  State<BookingLinksScreen> createState() => _BookingLinksScreenState();
}

class _BookingLinksScreenState extends State<BookingLinksScreen> {
  List<BookingLink> _bookingLinks = [];
  List<BookingContext> _contexts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final apiService = context.read<ApiService>();
      final links = await apiService.getBookingLinks();
      final contexts = await apiService.getContexts();
      setState(() {
        _bookingLinks = links;
        _contexts = contexts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _createBookingLink() async {
    final selectedContexts = await showDialog<List<String>>(
      context: context,
      builder: (context) => _ContextSelectionDialog(_contexts),
    );

    if (selectedContexts == null || selectedContexts.isEmpty) return;

    try {
      final apiService = context.read<ApiService>();
      await apiService.createBookingLink({
        'contexts': selectedContexts,
      });
      _loadData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Booking link created!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking Links'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: _createBookingLink,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _bookingLinks.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.link_off, size: 64, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text('No booking links yet'),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: _createBookingLink,
                        child: const Text('Create Your First Link'),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: ListView.builder(
                    itemCount: _bookingLinks.length,
                    itemBuilder: (context, index) {
                      final link = _bookingLinks[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          leading: const Icon(Icons.link, color: Colors.blue),
                          title: Text(link.slug),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Bookings: ${link.bookingCount}'),
                              if (link.expiresAt != null)
                                Text('Expires: ${link.expiresAt!.toString().split(' ')[0]}'),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.share),
                                onPressed: () async {
                                  final url = 'http://localhost:3000/book/${link.slug}';
                                  final uri = Uri.parse(url);
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.copy),
                                onPressed: () async {
                                  // Copy to clipboard
                                  final url = 'http://localhost:3000/book/${link.slug}';
                                  await Clipboard.setData(ClipboardData(text: url));
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Link copied to clipboard!')),
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}

class _ContextSelectionDialog extends StatefulWidget {
  final List<BookingContext> contexts;

  const _ContextSelectionDialog(this.contexts);

  @override
  State<_ContextSelectionDialog> createState() => _ContextSelectionDialogState();
}

class _ContextSelectionDialogState extends State<_ContextSelectionDialog> {
  final Set<String> _selectedContexts = {};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Contexts'),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: widget.contexts.length,
          itemBuilder: (context, index) {
            final contextItem = widget.contexts[index];
            return CheckboxListTile(
              title: Text(contextItem.name),
              value: _selectedContexts.contains(contextItem.id),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedContexts.add(contextItem.id);
                  } else {
                    _selectedContexts.remove(contextItem.id);
                  }
                });
              },
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _selectedContexts.isEmpty
              ? null
              : () => Navigator.pop(context, _selectedContexts.toList()),
          child: const Text('Create'),
        ),
      ],
    );
  }
}

