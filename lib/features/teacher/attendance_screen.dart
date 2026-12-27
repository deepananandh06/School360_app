import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../../core/models/attendance_models.dart';
import '../auth/session_provider.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  List<TeacherSubjectAssignment>? _assignments;
  TeacherSubjectAssignment? _selected;
  DateTime _date = DateTime.now();
  AttendanceSession _session = AttendanceSession.morning;

  List<AttendanceRecord>? _records;
  bool _alreadyMarked = false;
  bool _loadingRoster = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAssignments();
  }

  Future<void> _loadAssignments() async {
    final apis = context.read<AppApis>();
    final staffId = context.read<SessionProvider>().staffId;
    if (staffId == null) return;
    try {
      final all = await apis.academic.myAssignments(staffId);
      // Collapse duplicate subject rows that share the same class/section.
      final seen = <String>{};
      final combos = <TeacherSubjectAssignment>[];
      for (final a in all) {
        final key = '${a.academicYearId}-${a.classId}-${a.sectionId}';
        if (seen.add(key)) combos.add(a);
      }
      setState(() {
        _assignments = combos;
        _selected = combos.isNotEmpty ? combos.first : null;
      });
      if (_selected != null) _loadRoster();
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _loadRoster() async {
    final combo = _selected;
    if (combo == null) return;
    setState(() {
      _loadingRoster = true;
      _error = null;
      _records = null;
    });
    final apis = context.read<AppApis>();
    try {
      final existing = await apis.attendance.getClassAttendance(
        academicYearId: combo.academicYearId,
        classId: combo.classId,
        sectionId: combo.sectionId,
        date: _date,
        session: _session,
      );
      if (existing.isNotEmpty) {
        setState(() {
          _records = existing;
          _alreadyMarked = true;
        });
      } else {
        final roster = await apis.academic.classRoster(
          academicYearId: combo.academicYearId,
          classId: combo.classId,
          sectionId: combo.sectionId,
        );
        setState(() {
          _records = roster
              .map((s) => AttendanceRecord(
                    studentClassAssignmentId: s.id,
                    studentName: s.studentName,
                    rollNumber: s.rollNo,
                  ))
              .toList();
          _alreadyMarked = false;
        });
      }
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _loadingRoster = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _date = picked);
      _loadRoster();
    }
  }

  Future<void> _save() async {
    final records = _records;
    if (records == null || records.isEmpty) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final apis = context.read<AppApis>();
    try {
      if (_alreadyMarked) {
        for (final r in records) {
          if (r.attendanceId != null) {
            await apis.attendance.updateRecord(attendanceId: r.attendanceId!, status: r.status, remarks: r.remarks);
          }
        }
      } else {
        await apis.attendance.markAttendance(date: _date, session: _session, records: records);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Attendance saved')));
      }
      _loadRoster();
    } catch (e) {
      setState(() => _error = describeApiError(e));
    } finally {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mark attendance')),
      body: _assignments == null
          ? const Center(child: CircularProgressIndicator())
          : _assignments!.isEmpty
              ? const Center(child: Text('No classes are assigned to you yet.'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          DropdownButtonFormField<TeacherSubjectAssignment>(
                            initialValue: _selected,
                            decoration: const InputDecoration(labelText: 'Class'),
                            items: _assignments!
                                .map((a) => DropdownMenuItem(value: a, child: Text('${a.className} - ${a.sectionName}')))
                                .toList(),
                            onChanged: (v) {
                              setState(() => _selected = v);
                              _loadRoster();
                            },
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.calendar_today, size: 18),
                                  label: Text(DateFormat.yMMMd().format(_date)),
                                  onPressed: _pickDate,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SegmentedButton<AttendanceSession>(
                                  segments: const [
                                    ButtonSegment(value: AttendanceSession.morning, label: Text('AM')),
                                    ButtonSegment(value: AttendanceSession.afternoon, label: Text('PM')),
                                  ],
                                  selected: {_session},
                                  onSelectionChanged: (s) {
                                    setState(() => _session = s.first);
                                    _loadRoster();
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_alreadyMarked)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Already marked -- editing existing records',
                            style: TextStyle(color: Theme.of(context).colorScheme.secondary),
                          ),
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                      ),
                    Expanded(
                      child: _loadingRoster
                          ? const Center(child: CircularProgressIndicator())
                          : _records == null || _records!.isEmpty
                              ? const Center(child: Text('No students found for this class.'))
                              : ListView.builder(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  itemCount: _records!.length,
                                  itemBuilder: (context, index) {
                                    final record = _records![index];
                                    return Card(
                                      child: ListTile(
                                        title: Text(record.studentName),
                                        subtitle: record.rollNumber != null ? Text('Roll no. ${record.rollNumber}') : null,
                                        trailing: DropdownButton<AttendanceStatus>(
                                          value: record.status,
                                          items: AttendanceStatus.values
                                              .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
                                              .toList(),
                                          onChanged: (v) {
                                            if (v != null) setState(() => record.status = v);
                                          },
                                        ),
                                      ),
                                    );
                                  },
                                ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: FilledButton(
                          onPressed: (_records == null || _records!.isEmpty || _saving) ? null : _save,
                          child: _saving
                              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                              : const Text('Save attendance'),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
