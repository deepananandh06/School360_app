import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../../core/models/homework_models.dart';
import '../auth/session_provider.dart';

class HomeworkScreen extends StatefulWidget {
  const HomeworkScreen({super.key});

  @override
  State<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends State<HomeworkScreen> {
  List<Homework>? _homework;
  List<TeacherSubjectAssignment>? _assignments;
  String? _error;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final apis = context.read<AppApis>();
    final staffId = context.read<SessionProvider>().staffId;
    try {
      final page = await apis.homework.myPosted();
      final assignments = staffId != null ? await apis.academic.myAssignments(staffId) : <TeacherSubjectAssignment>[];
      setState(() {
        _homework = page.content;
        _assignments = assignments;
      });
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _delete(Homework h) async {
    setState(() => _deleting = true);
    try {
      await context.read<AppApis>().homework.delete(h.id);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      setState(() => _deleting = false);
    }
  }

  Future<void> _openCreateSheet() async {
    final assignments = _assignments;
    if (assignments == null || assignments.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No class/subject assignments found for you yet.')),
      );
      return;
    }
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _PostHomeworkSheet(assignments: assignments),
    );
    if (created == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Homework')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSheet,
        icon: const Icon(Icons.add),
        label: const Text('Post homework'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: TextStyle(color: scheme.error)),
              ),
            if (_homework == null && _error == null) const Center(child: CircularProgressIndicator()),
            if (_homework != null && _homework!.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40),
                child: Column(
                  children: [
                    Icon(Icons.menu_book_outlined, size: 40, color: scheme.outline),
                    const SizedBox(height: 10),
                    Text('No homework posted yet', style: TextStyle(color: scheme.outline)),
                  ],
                ),
              ),
            if (_homework != null)
              for (final h in _homework!)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700))),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: _deleting ? null : () => _delete(h),
                            tooltip: 'Delete',
                          ),
                        ],
                      ),
                      Text(
                        '${h.className} - ${h.sectionName} \u00b7 ${h.subjectName}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      if (h.description != null && h.description!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(h.description!),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(Icons.event_outlined, size: 14, color: scheme.outline),
                          const SizedBox(width: 4),
                          Text('Due ${DateFormat.yMMMd().format(h.dueDate)}', style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _PostHomeworkSheet extends StatefulWidget {
  const _PostHomeworkSheet({required this.assignments});
  final List<TeacherSubjectAssignment> assignments;

  @override
  State<_PostHomeworkSheet> createState() => _PostHomeworkSheetState();
}

class _PostHomeworkSheetState extends State<_PostHomeworkSheet> {
  late TeacherSubjectAssignment _selected = widget.assignments.first;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 1));
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _submit() async {
    if (_titleController.text.trim().isEmpty) {
      setState(() => _error = 'Title is required.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppApis>().homework.create(
            academicYearId: _selected.academicYearId,
            classId: _selected.classId,
            sectionId: _selected.sectionId,
            subjectId: _selected.subjectId,
            title: _titleController.text.trim(),
            description: _descriptionController.text.trim(),
            dueDate: _dueDate,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Post homework', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          DropdownButtonFormField<TeacherSubjectAssignment>(
            initialValue: _selected,
            decoration: const InputDecoration(labelText: 'Class - subject'),
            items: widget.assignments
                .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
                .toList(),
            onChanged: (v) => setState(() => _selected = v ?? _selected),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Description (optional)', alignLabelWithHint: true),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_outlined),
            label: Text('Due ${DateFormat.yMMMd().format(_dueDate)}'),
            onPressed: _pickDueDate,
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.5))
                  : const Text('Post'),
            ),
          ),
        ],
      ),
    );
  }
}
