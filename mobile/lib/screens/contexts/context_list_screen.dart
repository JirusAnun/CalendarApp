import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../models/context.dart';
import 'context_detail_screen.dart';

class ContextListScreen extends StatefulWidget {
  const ContextListScreen({super.key});

  @override
  State<ContextListScreen> createState() => _ContextListScreenState();
}

class _ContextListScreenState extends State<ContextListScreen> {
  List<BookingContext> _contexts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContexts();
  }

  Future<void> _loadContexts() async {
    setState(() => _isLoading = true);
    try {
      final apiService = context.read<ApiService>();
      final contexts = await apiService.getContexts();
      setState(() {
        _contexts = contexts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading contexts: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contexts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ContextDetailScreen(),
                ),
              ).then((_) => _loadContexts());
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _contexts.isEmpty
              ? const Center(child: Text('No contexts yet. Create one to get started!'))
              : RefreshIndicator(
                  onRefresh: _loadContexts,
                  child: ListView.builder(
                    itemCount: _contexts.length,
                    itemBuilder: (context, index) {
                      final contextItem = _contexts[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getContextColor(contextItem.id),
                            child: Text(
                              contextItem.name[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(contextItem.name),
                          subtitle: Text(contextItem.description ?? 'No description'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Switch(
                                value: contextItem.enabled,
                                onChanged: (value) async {
                                  try {
                                    final apiService = context.read<ApiService>();
                                    await apiService.updateContext(contextItem.id, {'enabled': value});
                                    _loadContexts();
                                    // Sync booking link with updated contexts
                                    try {
                                      await apiService.syncBookingLinkWithContexts();
                                    } catch (e) {
                                      debugPrint('Warning: Failed to sync booking link: $e');
                                    }
                                  } catch (e) {
                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Error: ${e.toString()}')),
                                      );
                                    }
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _showDeleteDialog(contextItem),
                                tooltip: 'Delete context',
                              ),
                            ],
                          ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ContextDetailScreen(context: contextItem),
                              ),
                            ).then((_) => _loadContexts());
                          },
                          onLongPress: () {
                            _showDeleteDialog(contextItem);
                          },
                        ),
                      );
                    },
                  ),
                ),
    );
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

  Future<void> _showDeleteDialog(BookingContext contextItem) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${contextItem.name}?'),
        content: const Text(
          'Are you sure you want to delete this context? '
          'This will permanently delete the context and all associated events. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final apiService = context.read<ApiService>();
        await apiService.deleteContext(contextItem.id);
        // Reload contexts immediately to reflect the deletion
        await _loadContexts();
        // Sync booking link after deletion
        try {
          await apiService.syncBookingLinkWithContexts();
        } catch (e) {
          debugPrint('Warning: Failed to sync booking link: $e');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Context deleted'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        debugPrint('Delete context error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}

