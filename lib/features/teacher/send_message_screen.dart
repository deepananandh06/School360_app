import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../auth/session_provider.dart';

class SendMessageScreen extends StatefulWidget {
  const SendMessageScreen({super.key});

  @override
  State<SendMessageScreen> createState() => _SendMessageScreenState();
}

class _SendMessageScreenState extends State<SendMessageScreen> {
  List<TeacherSubjectAssignment>? _assignments;
  TeacherSubjectAssignment? _selectedClass;
  List<StudentClassAssignment>? _roster;
  StudentClassAssignment? _selectedStudent;

  final _subjectController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _loadingRoster = false;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadAssignments() async {
    final apis = context.read<AppApis>();
    final staffId = context.read<SessionProvider>().staffId;
    if (staffId == null) return;
    try {
      final all = await apis.academic.myAssignments(staffId);
      final seen = <String>{};
      final combos = <TeacherSubjectAssignment>[];
      for (final a in all) {
        final key = '${a.academicYearId}-${a.classId}-${a.sectionId}';
        if (seen.add(key)) combos.add(a);
      }
      setState(() {
        _assignments = combos;
        _selectedClass = combos.isNotEmpty ? combos.first : null;
      });
      if (_selectedClass != null) _loadRoster();
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _loadRoster() async {
    final combo = _selectedClass;
    if (combo == null) return;
    setState(() {
      _loadingRoster = true;
      _roster = null;
      _selectedStudent = null;
    });
    final apis = context.read<AppApis>();
    try {
      final roster = await apis.academic.classRoster(
        academicYearId: combo.academicYearId,
        classId: combo.classId,
        sectionId: combo.sectionId,
      );
      setState(() {
        _roster = roster;
        _selectedStudent = roster.isNotEmpty ? roster.first : null;
      });
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _loadingRoster = false);
    }
  }

  Future<void> _send() async {
    final student = _selectedStudent;
    if (student == null || _bodyController.text.trim().isEmpty) return;
    setState(() {
      _sending = true;
      _error = null;
    });
    final apis = context.read<AppApis>();
    try {
      await apis.message.send(
        studentId: student.studentId,
        subject: _subjectController.text.trim().isEmpty ? null : _subjectController.text.trim(),
        body: _bodyController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Message sent')));
        _subjectController.clear();
        _bodyController.clear();
      }
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Message a parent')),
      body: _assignments == null
          ? const Center(child: CircularProgressIndicator())
          : _assignments!.isEmpty
              ? const Center(child: Text('No classes are assigned to you yet.'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    DropdownButtonFormField<TeacherSubjectAssignment>(
                      initialValue: _selectedClass,
                      decoration: const InputDecoration(labelText: 'Class'),
                      items: _assignments!
                          .map((a) => DropdownMenuItem(value: a, child: Text('${a.className} - ${a.sectionName}')))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _selectedClass = v);
                        _loadRoster();
                      },
                    ),
                    const SizedBox(height: 12),
                    if (_loadingRoster) const Center(child: CircularProgressIndicator()),
                    if (!_loadingRoster && _roster != null)
                      DropdownButtonFormField<StudentClassAssignment>(
                        initialValue: _selectedStudent,
                        decoration: const InputDecoration(labelText: 'Student'),
                        items: _roster!
                            .map((s) => DropdownMenuItem(value: s, child: Text(s.studentName)))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedStudent = v),
                      ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _subjectController,
                      decoration: const InputDecoration(labelText: 'Subject (optional)'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _bodyController,
                      decoration: const InputDecoration(labelText: 'Message'),
                      maxLines: 5,
                    ),
                    const SizedBox(height: 16),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    FilledButton.icon(
                      icon: const Icon(Icons.send),
                      onPressed: (_selectedStudent == null || _sending) ? null : _send,
                      label: _sending ? const Text('Sending...') : const Text('Send'),
                    ),
                  ],
                ),
    );
  }
}
