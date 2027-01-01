import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../../core/models/homework_models.dart';
import '../../core/models/staff_models.dart';
import '../../shared/widgets/paged_state.dart';
import '../auth/session_provider.dart';
import '../shared/home_card.dart';

class HomeworkScreen extends StatefulWidget {
  const HomeworkScreen({super.key});

  @override
  State<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends State<HomeworkScreen> with PagedState<HomeworkScreen, Homework> {
  List<TeacherSubjectAssignment>? _assignments;
  bool _deleting = false;

  @override
  Future<PageResult<Homework>> fetchPage(int page) => context.read<AppApis>().homework.myPosted(page: page);

  @override
  void initState() {
    super.initState();
    reload();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    final apis = context.read<AppApis>();
    final staffId = context.read<SessionProvider>().staffId;
    if (staffId == null) return;
    try {
      final assignments = await apis.academic.myAssignments(staffId);
      if (mounted) setState(() => _assignments = assignments);
    } catch (e) {
      if (mounted) setState(() => error = describeApiError(e));
    }
  }

  Future<void> _delete(Homework h) async {
    final confirmed = await confirmAction(context, 'Delete homework?', h.title, 'Delete');
    if (!confirmed || !mounted) return;
    setState(() => _deleting = true);
    try {
      await context.read<AppApis>().homework.delete(h.id);
      await reload();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      setState(() => _deleting = false);
    }
  }

  /// Posts new homework, or edits [existing].
  Future<void> _openSheet([Homework? existing]) async {
    final assignments = _assignments ?? <TeacherSubjectAssignment>[];
    if (assignments.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No class/subject assignments found for you yet.')),
      );
      return;
    }
    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _PostHomeworkSheet(assignments: assignments, existing: existing),
    );
    if (created == true) reload();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Homework')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openSheet(),
        icon: const Icon(Icons.add),
        label: const Text('Post homework'),
      ),
      body: RefreshIndicator(
        onRefresh: reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(error!, style: TextStyle(color: scheme.error)),
              ),
            if (items == null && error == null) const Center(child: CircularProgressIndicator()),
            if (items != null && items!.isEmpty)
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
            if (items != null)
              for (final h in items!)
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
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            onPressed: () => _openSheet(h),
                            tooltip: 'Edit',
                          ),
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
            loadMoreButton(),
          ],
        ),
      ),
    );
  }
}

class _PostHomeworkSheet extends StatefulWidget {
  const _PostHomeworkSheet({required this.assignments, this.existing});
  final List<TeacherSubjectAssignment> assignments;
  final Homework? existing;

  @override
  State<_PostHomeworkSheet> createState() => _PostHomeworkSheetState();
}

class _PostHomeworkSheetState extends State<_PostHomeworkSheet> {
  /// Null only when editing homework for a class the teacher no longer has;
  /// it then keeps its original class and subject.
  late TeacherSubjectAssignment? _selected = _initialAssignment();
  late final _titleController = TextEditingController(text: widget.existing?.title);
  late final _descriptionController = TextEditingController(text: widget.existing?.description);
  late DateTime _dueDate = widget.existing?.dueDate ?? DateTime.now().add(const Duration(days: 1));

  TeacherSubjectAssignment? _initialAssignment() {
    final h = widget.existing;
    if (h == null) return widget.assignments.first;
    for (final a in widget.assignments) {
      if (a.academicYearId == h.academicYearId &&
          a.classId == h.classId &&
          a.sectionId == h.sectionId &&
          a.subjectId == h.subjectId) {
        return a;
      }
    }
    return null;
  }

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
      firstDate: _dueDate.isBefore(DateTime.now()) ? _dueDate : DateTime.now(),
      lastDate: _dueDate.add(const Duration(days: 120)),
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
      final api = context.read<AppApis>().homework;
      final h = widget.existing;
      final a = _selected;
      final academicYearId = a?.academicYearId ?? h!.academicYearId;
      final classId = a?.classId ?? h!.classId;
      final sectionId = a?.sectionId ?? h!.sectionId;
      final subjectId = a?.subjectId ?? h!.subjectId;
      final title = _titleController.text.trim();
      final description = _descriptionController.text.trim();
      if (h == null) {
        await api.create(
          academicYearId: academicYearId,
          classId: classId,
          sectionId: sectionId,
          subjectId: subjectId,
          title: title,
          description: description,
          dueDate: _dueDate,
        );
      } else {
        await api.update(
          h.id,
          academicYearId: academicYearId,
          classId: classId,
          sectionId: sectionId,
          subjectId: subjectId,
          title: title,
          description: description,
          dueDate: _dueDate,
        );
      }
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
          Text(widget.existing == null ? 'Post homework' : 'Edit homework', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          if (widget.assignments.isNotEmpty) DropdownButtonFormField<TeacherSubjectAssignment>(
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
                  : Text(widget.existing == null ? 'Post' : 'Save'),
            ),
          ),
        ],
      ),
    );
  }
}
