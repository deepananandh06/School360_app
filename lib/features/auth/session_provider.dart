import 'package:flutter/foundation.dart';

import '../../core/api/api_exception.dart';
import '../../core/api/app_apis.dart';
import '../../core/models/auth_models.dart';
import '../../core/storage/token_storage.dart';

class SessionProvider extends ChangeNotifier {
  SessionProvider(this._apis);

  final AppApis _apis;

  SessionData? _session;
  int? _staffId;
  bool _initializing = true;
  bool _busy = false;
  String? _error;

  SessionData? get session => _session;
  int? get staffId => _staffId;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get error => _error;
  bool get isLoggedIn => _session != null;

  UserRole get role => _session == null ? UserRole.unknown : UserRole.fromApi(_session!.role);

  /// True once a teacher/non-teaching user's staff profile has been
  /// resolved (auto-matched or manually picked); parents don't need this.
  bool get needsStaffLink => role.isTeacher && _staffId == null;

  Future<void> restore() async {
    try {
      // A hard timeout: if the platform's secure-storage/prefs channel
      // never responds (seen on some test/CI hosts with no real secure
      // storage backing), the app must still reach the login screen
      // instead of being stuck on the splash screen forever.
      _session = await TokenStorage.instance.loadSession().timeout(const Duration(seconds: 5));
      if (_session != null && role.isTeacher) {
        _staffId = await TokenStorage.instance.loadStaffId().timeout(const Duration(seconds: 5));
      }
    } catch (_) {
      _session = null;
      _staffId = null;
    }
    _initializing = false;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _apis.auth.login(username, password);
      await TokenStorage.instance.saveSession(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        userId: result.userId,
        username: result.username,
        role: result.role.apiValue,
        schoolId: result.schoolId,
        schoolName: result.schoolName,
      );
      _session = SessionData(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        userId: result.userId,
        username: result.username,
        role: result.role.apiValue,
        schoolId: result.schoolId,
        schoolName: result.schoolName,
      );
      if (result.role.isTeacher) {
        await _resolveStaffId(result.username, result.role);
      }
      return true;
    } catch (e) {
      _error = describeApiError(e);
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// GET /api/auth/me resolves staffId server-side from the user's own
  /// Staff link and is authoritative -- try that first. The employeeCode
  /// == username guess is only a fallback for the rare account that was
  /// created without that link being set, so the UI still has something
  /// better than the manual picker to try before giving up.
  Future<void> _resolveStaffId(String username, UserRole role) async {
    try {
      final me = await _apis.auth.me();
      if (me.staffId != null) {
        _staffId = me.staffId;
        await TokenStorage.instance.saveStaffId(_staffId!);
        return;
      }
    } catch (_) {
      // Fall through to the heuristic below.
    }
    try {
      final page = await _apis.staff.byType(role.staffType);
      final matches = page.content.where((s) => s.employeeCode == username);
      if (matches.isNotEmpty) {
        _staffId = matches.first.id;
        await TokenStorage.instance.saveStaffId(_staffId!);
      }
    } catch (_) {
      // Leave staffId null; the UI falls back to a manual picker screen.
    }
  }

  Future<void> setManualStaffId(int id) async {
    _staffId = id;
    await TokenStorage.instance.saveStaffId(id);
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _session;
    await _clearLocal();
    if (current != null) {
      await _apis.auth.logout(current.refreshToken);
    }
  }

  /// Called by ApiClient when a refresh attempt fails -- the refresh
  /// token itself has expired or been revoked, so the only way forward
  /// is to sign in again.
  Future<void> expireSession() async {
    await _clearLocal();
  }

  Future<void> _clearLocal() async {
    await TokenStorage.instance.clear();
    _session = null;
    _staffId = null;
    notifyListeners();
  }
}
