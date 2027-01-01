import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/api/app_apis.dart';
import '../shared/announcements_screen.dart';
import '../shared/home_card.dart';
import '../shared/notifications_screen.dart';
import '../auth/change_password_dialog.dart';
import '../auth/session_provider.dart';
import 'attendance_screen.dart';
import 'homework_screen.dart';
import 'leave_requests_screen.dart';
import 'marks_entry_screen.dart';
import 'payroll_screen.dart';
import 'send_message_screen.dart';
import 'staff_attendance_screen.dart';
import 'timetable_screen.dart';

class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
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
    final isTeaching = session.role.isTeachingStaff;
    return Scaffold(
      appBar: AppBar(
        title: Text(isTeaching ? 'Teacher' : 'Staff'),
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Signed in as ${session.session?.username ?? ''}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 20),
          const SectionHeader('Classroom'),
          HomeCard(
            icon: Icons.calendar_month,
            color: const Color(0xFF2563EB),
            title: 'My timetable',
            subtitle: 'Weekly class schedule',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TimetableScreen()),
            ),
          ),
          if (isTeaching) ...[
            HomeCard(
              icon: Icons.fact_check_outlined,
              color: const Color(0xFFD97706),
              title: 'Mark student attendance',
              subtitle: 'Pick a class and mark today\'s attendance',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AttendanceScreen()),
              ),
            ),
            HomeCard(
              icon: Icons.grade_outlined,
              color: const Color(0xFF0D9488),
              title: 'Enter marks',
              subtitle: 'Record exam marks for your classes',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MarksEntryScreen()),
              ),
            ),
            HomeCard(
              icon: Icons.menu_book_outlined,
              color: const Color(0xFF9333EA),
              title: 'Homework',
              subtitle: 'Post and manage homework',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HomeworkScreen()),
              ),
            ),
            HomeCard(
              icon: Icons.mail_outline,
              color: const Color(0xFF7C3AED),
              title: 'Message a parent',
              subtitle: 'Send a note about a student',
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SendMessageScreen()),
              ),
            ),
          ],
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
          const SizedBox(height: 8),
          const SectionHeader('Me'),
          HomeCard(
            icon: Icons.fingerprint,
            color: const Color(0xFF16A34A),
            title: 'My attendance',
            subtitle: 'Check in from this device, on the school WiFi',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const StaffAttendanceScreen()),
            ),
          ),
          HomeCard(
            icon: Icons.receipt_long_outlined,
            color: const Color(0xFF0EA5E9),
            title: 'My payslips',
            subtitle: 'Monthly salary breakdown and payment status',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PayrollScreen()),
            ),
          ),
          HomeCard(
            icon: Icons.beach_access_outlined,
            color: const Color(0xFFCA8A04),
            title: 'Leave requests',
            subtitle: 'Apply for leave and track approvals',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const LeaveRequestsScreen()),
            ),
          ),
        ],
      ),
    );
  }
}
