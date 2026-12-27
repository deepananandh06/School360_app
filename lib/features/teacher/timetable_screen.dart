import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/academic_models.dart';
import '../auth/session_provider.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  List<TimetableEntry>? _entries;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final apis = context.read<AppApis>();
    final session = context.read<SessionProvider>();
    final staffId = session.staffId;
    if (staffId == null) return;
    try {
      // The timetable endpoint needs an academicYearId; we derive the
      // teacher's current one from their subject assignments since there
      // is no "current academic year" endpoint exposed to this role.
      final assignments = await apis.academic.myAssignments(staffId);
      if (assignments.isEmpty) {
        setState(() => _entries = []);
        return;
      }
      final academicYearId = assignments.first.academicYearId;
      final entries = await apis.academic.myTimetable(academicYearId: academicYearId, teacherId: staffId);
      entries.sort((a, b) {
        final dayCompare = weekDays.indexOf(a.dayOfWeek).compareTo(weekDays.indexOf(b.dayOfWeek));
        return dayCompare != 0 ? dayCompare : a.periodNumber.compareTo(b.periodNumber);
      });
      setState(() => _entries = entries);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My timetable')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return _scrollableMessage(_error!, isError: true);
    }
    if (_entries == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_entries!.isEmpty) {
      return _scrollableMessage('No timetable entries found.');
    }

    final byDay = <String, List<TimetableEntry>>{};
    for (final e in _entries!) {
      byDay.putIfAbsent(e.dayOfWeek, () => []).add(e);
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final day in weekDays)
          if (byDay.containsKey(day)) ...[
            Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: Text(_titleCase(day), style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final entry in byDay[day]!)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${entry.periodNumber}')),
                  title: Text('${entry.className} - ${entry.sectionName} \u00b7 ${entry.subjectName}'),
                  subtitle: Text(
                    '${entry.startTime} - ${entry.endTime}'
                    '${entry.roomNumber != null ? ' \u00b7 Room ${entry.roomNumber}' : ''}',
                  ),
                ),
              ),
          ],
      ],
    );
  }

  Widget _scrollableMessage(String message, {bool isError = false}) {
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: isError ? TextStyle(color: Theme.of(context).colorScheme.error) : null,
          ),
        ),
      ],
    );
  }

  String _titleCase(String s) => s.isEmpty ? s : '${s[0]}${s.substring(1).toLowerCase()}';
}
