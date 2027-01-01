import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/student_models.dart';
import '../shared/announcements_screen.dart';
import '../shared/home_card.dart';
import '../shared/notifications_screen.dart';
import '../auth/change_password_dialog.dart';
import '../auth/session_provider.dart';
import 'child_detail_screen.dart';

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  List<StudentSummary>? _children;
  String? _error;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _loadUnreadCount();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final children = await context.read<AppApis>().student.myChildren();
      setState(() => _children = children);
    } catch (e) {
      setState(() => _error = describeApiError(e));
    }
  }

  Future<void> _loadUnreadCount() async {
    try {
      final count = await context.read<AppApis>().notification.unreadCount();
      if (mounted) setState(() => _unreadCount = count);
    } catch (_) {
      // Non-fatal: the badge just stays at its last known value.
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionProvider>();
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent'),
        actions: [
          IconButton(
            icon: Badge(
              isLabelVisible: _unreadCount > 0,
              label: Text('$_unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            tooltip: 'Notifications',
            onPressed: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
              _loadUnreadCount();
            },
          ),
          IconButton(
            icon: const Icon(Icons.lock_reset),
            tooltip: 'Change password',
            onPressed: () => changePasswordAndSignOut(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () async {
              if (await confirmLogout(context) && context.mounted) {
                context.read<SessionProvider>().logout();
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Signed in as ${session.session?.username ?? ''}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            const SectionHeader('Children'),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(_error!, style: TextStyle(color: scheme.error)),
              ),
            if (_children == null && _error == null)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
            if (_children != null && _children!.isEmpty)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No linked children found.'))),
            if (_children != null)
              for (final child in _children!)
                HomeCard(
                  icon: Icons.child_care,
                  color: const Color(0xFF2563EB),
                  title: child.fullName,
                  subtitle: 'Admission no. ${child.admissionNumber}',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ChildDetailScreen(student: child)),
                  ),
                ),
            const SizedBox(height: 8),
            const SectionHeader('School'),
            HomeCard(
              icon: Icons.campaign_outlined,
              color: const Color(0xFFE11D48),
              title: 'Announcements',
              subtitle: 'School-wide and class notices',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AnnouncementsScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
