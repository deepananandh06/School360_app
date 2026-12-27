import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/staff_models.dart';
import '../auth/session_provider.dart';

/// Shown once, when a teacher/non-teaching login couldn't be auto-matched
/// to a staff record by employeeCode == username (the same gap the web
/// app's TeacherProfilePicker works around -- there is no "my staff
/// profile" endpoint on the backend).
class StaffLinkPickerScreen extends StatefulWidget {
  const StaffLinkPickerScreen({super.key});

  @override
  State<StaffLinkPickerScreen> createState() => _StaffLinkPickerScreenState();
}

class _StaffLinkPickerScreenState extends State<StaffLinkPickerScreen> {
  List<StaffSummary>? _staff;
  String? _error;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final apis = context.read<AppApis>();
    final session = context.read<SessionProvider>();
    try {
      final page = await apis.staff.byType(session.role.staffType);
      setState(() => _staff = page.content);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = (_staff ?? [])
        .where((s) => s.fullName.toLowerCase().contains(_query.toLowerCase()) ||
            s.employeeCode.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Which profile is yours?')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'We could not automatically match your login to a staff record. '
              'Search for your name below and select it once.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by name or employee code',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          if (_staff == null && _error == null) const Expanded(child: Center(child: CircularProgressIndicator())),
          if (_staff != null)
            Expanded(
              child: ListView.builder(
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final s = filtered[index];
                  return ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.person)),
                    title: Text(s.fullName),
                    subtitle: Text(s.employeeCode),
                    onTap: () => context.read<SessionProvider>().setManualStaffId(s.id),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
