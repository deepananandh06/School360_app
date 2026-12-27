import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../../core/models/exam_models.dart';
import '../../core/models/marks_models.dart';
import '../../core/utils/file_opener.dart';
import '../auth/session_provider.dart';

/// Enter marks for one exam/class/subject. There is no "roster for this
/// exam subject" endpoint, so the class roster and any already-entered
/// marks are merged client-side, the same way AttendanceScreen merges
/// the roster with any attendance already marked for the day.
class MarksEntryScreen extends StatefulWidget {
  const MarksEntryScreen({super.key});

  @override
  State<MarksEntryScreen> createState() => _MarksEntryScreenState();
}

class _MarksEntryScreenState extends State<MarksEntryScreen> {
  List<TeacherSubjectAssignment>? _assignments;
  List<Exam>? _exams;
  TeacherSubjectAssignment? _selectedAssignment;
  Exam? _selectedExam;

  ExamSubject? _examSubject;
  int? _maxMarks;
  List<StudentMarkEntry>? _entries;
  final Map<int, TextEditingController> _controllers = {};

  bool _loadingRoster = false;
  bool _saving = false;
  String? _error;
  int? _downloadingStudentId;

  @override
  void initState() {
    super.initState();
    _loadPickers();
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadPickers() async {
    final apis = context.read<AppApis>();
    final staffId = context.read<SessionProvider>().staffId;
    if (staffId == null) return;
    try {
      final assignments = await apis.academic.myAssignments(staffId);
      final exams = (await apis.exam.getAll(size: 50)).content;
      setState(() {
        _assignments = assignments;
        _exams = exams;
        _selectedAssignment = assignments.isNotEmpty ? assignments.first : null;
        _selectedExam = exams.isNotEmpty ? exams.first : null;
      });
      await _loadRoster();
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _loadRoster() async {
    final assignment = _selectedAssignment;
    final exam = _selectedExam;
    if (assignment == null || exam == null) return;
    setState(() {
      _loadingRoster = true;
      _error = null;
      _examSubject = null;
      _entries = null;
    });
    final apis = context.read<AppApis>();
    try {
      final subjects = await apis.exam.subjectsForExam(exam.id);
      final match = subjects
          .where((s) => s.classId == assignment.classId && s.subjectId == assignment.subjectId)
          .firstOrNull;
      if (match == null) {
        setState(() {
          _error = 'No "${assignment.subjectName}" paper has been scheduled for ${assignment.className} in this exam yet.';
        });
        return;
      }

      final roster = await apis.academic.classRoster(
        academicYearId: assignment.academicYearId,
        classId: assignment.classId,
        sectionId: assignment.sectionId,
      );
      final existing = await apis.marks.marksForExamSubject(match.id);
      final existingByStudent = {for (final m in existing) m.studentId: m};

      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();

      final entries = roster.map((s) {
        final existingMark = existingByStudent[s.studentId];
        final entry = StudentMarkEntry(
          markId: existingMark?.id,
          studentId: s.studentId,
          studentName: s.studentName,
          rollNumber: s.rollNo,
          marksObtained: existingMark?.marksObtained ?? 0,
          remarks: existingMark?.remarks,
        );
        _controllers[s.studentId] = TextEditingController(
          text: existingMark != null ? existingMark.marksObtained.toStringAsFixed(0) : '',
        );
        return entry;
      }).toList();

      setState(() {
        _examSubject = match;
        _maxMarks = match.maxMarks;
        _entries = entries;
      });
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _loadingRoster = false);
    }
  }

  Future<void> _save() async {
    final examSubject = _examSubject;
    final entries = _entries;
    if (examSubject == null || entries == null || entries.isEmpty) return;
    for (final entry in entries) {
      final text = _controllers[entry.studentId]?.text.trim() ?? '';
      entry.marksObtained = double.tryParse(text) ?? 0;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppApis>().marks.bulkEnterMarks(examSubjectId: examSubject.id, entries: entries);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Marks saved')));
      }
      await _loadRoster();
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _downloadReportCard(StudentMarkEntry entry) async {
    final exam = _selectedExam;
    if (exam == null) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _downloadingStudentId = entry.studentId);
    try {
      final bytes = await context.read<AppApis>().marks.downloadReportCardPdf(
            studentId: entry.studentId,
            examId: exam.id,
          );
      final error = await openDownloadedBytes(bytes, 'report-card-${entry.studentId}-${exam.id}.pdf');
      if (error != null) {
        messenger.showSnackBar(SnackBar(content: Text('Could not open PDF: $error')));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(describeApiError(e))));
    } finally {
      if (mounted) setState(() => _downloadingStudentId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final assignments = _assignments;
    final exams = _exams;

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      appBar: AppBar(title: const Text('Enter marks')),
      body: assignments == null || exams == null
          ? const Center(child: CircularProgressIndicator())
          : assignments.isEmpty
              ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No classes are assigned to you yet.')))
              : exams.isEmpty
                  ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No exams have been scheduled yet.')))
                  : Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              DropdownButtonFormField<TeacherSubjectAssignment>(
                                initialValue: _selectedAssignment,
                                decoration: const InputDecoration(labelText: 'Class - subject'),
                                items: assignments.map((a) => DropdownMenuItem(value: a, child: Text(a.label))).toList(),
                                onChanged: (v) {
                                  setState(() => _selectedAssignment = v);
                                  _loadRoster();
                                },
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<Exam>(
                                initialValue: _selectedExam,
                                decoration: const InputDecoration(labelText: 'Exam'),
                                items: exams.map((e) => DropdownMenuItem(value: e, child: Text('${e.name} (${e.typeLabel})'))).toList(),
                                onChanged: (v) {
                                  setState(() => _selectedExam = v);
                                  _loadRoster();
                                },
                              ),
                            ],
                          ),
                        ),
                        if (_maxMarks != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text('Max marks: $_maxMarks', style: Theme.of(context).textTheme.bodySmall),
                            ),
                          ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(_error!, style: TextStyle(color: scheme.error)),
                          ),
                        Expanded(
                          child: _loadingRoster
                              ? const Center(child: CircularProgressIndicator())
                              : (_entries == null || _entries!.isEmpty)
                                  ? const Center(child: Text('No students to show.'))
                                  : ListView.builder(
                                      padding: const EdgeInsets.symmetric(horizontal: 16),
                                      itemCount: _entries!.length,
                                      itemBuilder: (context, index) {
                                        final entry = _entries![index];
                                        return Card(
                                          child: ListTile(
                                            title: Text(entry.studentName),
                                            subtitle: entry.rollNumber != null ? Text('Roll no. ${entry.rollNumber}') : null,
                                            trailing: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                SizedBox(
                                                  width: 56,
                                                  child: TextField(
                                                    controller: _controllers[entry.studentId],
                                                    keyboardType: TextInputType.number,
                                                    textAlign: TextAlign.center,
                                                    decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: 'Download report card PDF',
                                                  icon: _downloadingStudentId == entry.studentId
                                                      ? const SizedBox(
                                                          height: 18,
                                                          width: 18,
                                                          child: CircularProgressIndicator(strokeWidth: 2),
                                                        )
                                                      : const Icon(Icons.picture_as_pdf_outlined, size: 20),
                                                  onPressed: _downloadingStudentId != null ? null : () => _downloadReportCard(entry),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                        ),
                        if (_entries != null && _entries!.isNotEmpty)
                          SafeArea(
                            top: false,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: FilledButton(
                                onPressed: _saving ? null : _save,
                                child: _saving
                                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                                    : const Text('Save marks'),
                              ),
                            ),
                          ),
                      ],
                    ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
