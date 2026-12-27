import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/api/app_apis.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/login_screen.dart';
import 'features/auth/session_provider.dart';
import 'features/parent/parent_home_screen.dart';
import 'features/teacher/staff_link_picker_screen.dart';
import 'features/teacher/teacher_home_screen.dart';

void main() {
  runApp(const School360App());
}

class School360App extends StatefulWidget {
  const School360App({super.key});

  @override
  State<School360App> createState() => _School360AppState();
}

class _School360AppState extends State<School360App> {
  late final AppApis _apis;
  late final SessionProvider _session;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _apis = AppApis(onSessionExpired: () {});
    _session = SessionProvider(_apis);
    _apis.client.onSessionExpired = () => _session.expireSession();
    _router = _buildRouter(_session);
    _session.restore();
  }

  GoRouter _buildRouter(SessionProvider session) {
    return GoRouter(
      refreshListenable: session,
      initialLocation: '/splash',
      routes: [
        GoRoute(path: '/splash', builder: (context, state) => const _SplashScreen()),
        GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
        GoRoute(path: '/link-staff', builder: (context, state) => const StaffLinkPickerScreen()),
        GoRoute(path: '/teacher', builder: (context, state) => const TeacherHomeScreen()),
        GoRoute(path: '/parent', builder: (context, state) => const ParentHomeScreen()),
      ],
      redirect: (context, state) {
        if (session.initializing) return '/splash';
        final loc = state.matchedLocation;

        if (!session.isLoggedIn) {
          return loc == '/login' ? null : '/login';
        }

        if (session.role.isTeacher && session.needsStaffLink) {
          return loc == '/link-staff' ? null : '/link-staff';
        }

        final home = session.role.isParent ? '/parent' : '/teacher';
        final onAuthScreens = loc == '/login' || loc == '/splash' || loc == '/link-staff';
        if (onAuthScreens) return home;
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppApis>.value(value: _apis),
        ChangeNotifierProvider<SessionProvider>.value(value: _session),
      ],
      child: MaterialApp.router(
        title: 'School360',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: _router,
      ),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
