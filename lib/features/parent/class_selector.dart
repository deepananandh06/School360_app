import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/parent_models.dart';

/// Attendance and homework are keyed by the child's class-roll id, which the
/// parent cannot know. They pick year, class and section instead, and the id is
/// read from that roster (which the backend limits to their own children).
/// The choice is remembered per child.
class ClassSelector extends StatefulWidget {
  const ClassSelector({super.key, required this.studentId, required this.builder});

  final int studentId;
  final Widget Function(BuildContext context, int studentClassAssignmentId) builder;

  @override
  State<ClassSelector> createState() => _ClassSelectorState();
}

class _ClassSelectorState extends State<ClassSelector> {
  List<NamedRef>? _classes;
  List<NamedRef> _sections = [];
  int? _yearId;
  int? _classId;
  int? _sectionId;
  int? _assignmentId;
  bool _searching = false;
  String? _error;

  /// Taken from the class list, so the parent needs no academic-year permission.
  List<NamedRef> get _years => {
        for (final c in _classes ?? <NamedRef>[])
          if (c.academicYearId != null)
            c.academicYearId!: NamedRef(id: c.academicYearId!, name: c.academicYearName ?? '${c.academicYearId}'),
      }.values.toList();

  String get _prefsKey => 'class_selection_${widget.studentId}';

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final api = context.read<AppApis>().parent;
    try {
      final classes = await api.classes();
      final prefs = await SharedPreferences.getInstance();
      final saved = (prefs.getStringList(_prefsKey) ?? []).map(int.tryParse).toList();
      if (!mounted) return;
      setState(() => _classes = classes);
      if (saved.length != 3) return;
      final yearId = saved[0], classId = saved[1], sectionId = saved[2];
      if (!classes.any((c) => c.id == classId && c.academicYearId == yearId)) return;
      final sections = await api.sections(classId!);
      if (!mounted || !sections.any((s) => s.id == sectionId)) return;
      setState(() {
        _yearId = yearId;
        _classId = classId;
        _sectionId = sectionId;
        _sections = sections;
      });
      await _findChild();
    } catch (e) {
      if (mounted) setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _selectClass(int? classId) async {
    setState(() {
      _classId = classId;
      _sectionId = null;
      _sections = [];
      _assignmentId = null;
      _error = null;
    });
    if (classId == null) return;
    try {
      final sections = await context.read<AppApis>().parent.sections(classId);
      if (mounted && _classId == classId) setState(() => _sections = sections);
    } catch (e) {
      if (mounted) setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _findChild() async {
    final yearId = _yearId, classId = _classId, sectionId = _sectionId;
    setState(() {
      _assignmentId = null;
      _error = null;
    });
    if (yearId == null || classId == null || sectionId == null) return;
    setState(() => _searching = true);
    // A later selection supersedes this lookup.
    bool stale() => !mounted || yearId != _yearId || classId != _classId || sectionId != _sectionId;
    try {
      final roster = await context.read<AppApis>().academic.classRoster(
            academicYearId: yearId,
            classId: classId,
            sectionId: sectionId,
          );
      if (stale()) return;
      final mine = roster.where((r) => r.studentId == widget.studentId).toList();
      if (mine.isEmpty) {
        setState(() => _error = 'Your child is not in this class. Check the year, class and section.');
        return;
      }
      setState(() => _assignmentId = mine.first.id);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, ['$yearId', '$classId', '$sectionId']);
    } catch (e) {
      if (!stale()) setState(() => _error = describeApiError(e));
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  Widget _dropdown(String label, int? value, List<NamedRef> options, ValueChanged<int?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int>(
        key: ValueKey('$label-$value-${options.length}'),
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [for (final o in options) DropdownMenuItem(value: o.id, child: Text(o.name))],
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final classes = _classes;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (classes == null && _error == null) const Center(child: CircularProgressIndicator()),
        if (classes != null) ...[
          _dropdown('Academic year', _yearId, _years, (v) {
            setState(() => _yearId = v);
            _selectClass(null);
          }),
          _dropdown('Class', _classId, classes.where((c) => c.academicYearId == _yearId).toList(), _selectClass),
          _dropdown('Section', _sectionId, _sections, (v) {
            setState(() => _sectionId = v);
            _findChild();
          }),
        ],
        if (_error != null) Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        if (_searching) const Center(child: CircularProgressIndicator()),
        if (_assignmentId != null)
          KeyedSubtree(key: ValueKey(_assignmentId), child: widget.builder(context, _assignmentId!)),
      ],
    );
  }
}
