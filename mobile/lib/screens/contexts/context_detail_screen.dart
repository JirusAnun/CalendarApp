import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../models/context.dart';

class ContextDetailScreen extends StatefulWidget {
  final BookingContext? context;

  const ContextDetailScreen({super.key, this.context});

  @override
  State<ContextDetailScreen> createState() => _ContextDetailScreenState();
}

class _ContextDetailScreenState extends State<ContextDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  bool _enabled = true;
  String _visibility = 'public';
  List<int> _selectedDays = [1, 2, 3, 4, 5];
  List<TimeRange> _timeRanges = [TimeRange(start: '09:00', end: '17:00')];

  @override
  void initState() {
    super.initState();
    if (widget.context != null) {
      _nameController = TextEditingController(text: widget.context!.name);
      _descriptionController = TextEditingController(text: widget.context!.description);
      _enabled = widget.context!.enabled;
      _visibility = widget.context!.visibility;
      _selectedDays = widget.context!.availabilityRules.daysOfWeek;
      _timeRanges = widget.context!.availabilityRules.timeRanges;
    } else {
      _nameController = TextEditingController();
      _descriptionController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    try {
      final apiService = context.read<ApiService>();
      final data = {
        'name': _nameController.text,
        'description': _descriptionController.text.isEmpty ? null : _descriptionController.text,
        'enabled': _enabled,
        'visibility': _visibility,
        'availabilityRules': {
          'daysOfWeek': _selectedDays,
          'timeRanges': _timeRanges.map((e) => e.toJson()).toList(),
        },
      };

      if (widget.context != null) {
        await apiService.updateContext(widget.context!.id, data);
      } else {
        await apiService.createContext(data);
      }

      // Sync booking link with updated contexts
      try {
        await apiService.syncBookingLinkWithContexts();
      } catch (e) {
        debugPrint('Warning: Failed to sync booking link: $e');
      }

      if (mounted) {
        Navigator.pop(context);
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
        title: Text(widget.context != null ? 'Edit Context' : 'New Context'),
        actions: [
          if (widget.context != null)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: () => _showDeleteDialog(context),
              tooltip: 'Delete context',
            ),
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _save,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            SwitchListTile(
              title: const Text('Enabled'),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _visibility,
              decoration: const InputDecoration(
                labelText: 'Visibility',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'public', child: Text('Public')),
                DropdownMenuItem(value: 'private', child: Text('Private')),
              ],
              onChanged: (value) => setState(() => _visibility = value!),
            ),
            const SizedBox(height: 24),
            const Text('Availability Rules', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Days of Week'),
            Wrap(
              spacing: 8,
              children: List.generate(7, (index) {
                final dayNames = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
                final isSelected = _selectedDays.contains(index);
                return FilterChip(
                  label: Text(dayNames[index]),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedDays.add(index);
                      } else {
                        _selectedDays.remove(index);
                      }
                    });
                  },
                );
              }),
            ),
            const SizedBox(height: 16),
            const Text('Time Ranges'),
            ..._timeRanges.asMap().entries.map((entry) {
              final index = entry.key;
              final range = entry.value;
              return Card(
                child: ListTile(
                  title: Text('${range.start} - ${range.end}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () {
                      setState(() => _timeRanges.removeAt(index));
                    },
                  ),
                ),
              );
            }),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => _timeRanges.add(TimeRange(start: '09:00', end: '17:00')));
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Time Range'),
            ),
            if (widget.context != null) ...[
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _showDeleteDialog(context),
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('Delete Context', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.red),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showDeleteDialog(BuildContext context) async {
    if (widget.context == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${widget.context!.name}?'),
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
        await apiService.deleteContext(widget.context!.id);
        // Sync booking link after deletion
        try {
          await apiService.syncBookingLinkWithContexts();
        } catch (e) {
          debugPrint('Warning: Failed to sync booking link: $e');
        }
        if (mounted) {
          Navigator.pop(context);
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

