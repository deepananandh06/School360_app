import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SessionData {
  final String accessToken;
  final String refreshToken;
  final int userId;
  final String username;
  final String role;
  final int? schoolId;
  final String? schoolName;

  const SessionData({
    required this.accessToken,
    required this.refreshToken,
    required this.userId,
    required this.username,
    required this.role,
    this.schoolId,
    this.schoolName,
  });
}

/// Tokens go in secure (encrypted) storage; everything else is plain
/// shared_preferences since none of it is a credential by itself.
class TokenStorage {
  TokenStorage._();
  static final TokenStorage instance = TokenStorage._();

  final _secure = const FlutterSecureStorage();

  static const _kAccessToken = 'access_token';
  static const _kRefreshToken = 'refresh_token';
  static const _kUserId = 'user_id';
  static const _kUsername = 'username';
  static const _kRole = 'role';
  static const _kSchoolId = 'school_id';
  static const _kSchoolName = 'school_name';
  static const _kStaffId = 'cached_staff_id';

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required int userId,
    required String username,
    required String role,
    int? schoolId,
    String? schoolName,
  }) async {
    await Future.wait([
      _secure.write(key: _kAccessToken, value: accessToken),
      _secure.write(key: _kRefreshToken, value: refreshToken),
    ]);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kUserId, userId);
    await prefs.setString(_kUsername, username);
    await prefs.setString(_kRole, role);
    if (schoolId != null) await prefs.setInt(_kSchoolId, schoolId);
    if (schoolName != null) await prefs.setString(_kSchoolName, schoolName);
  }

  Future<void> updateTokens({required String accessToken, required String refreshToken}) async {
    await Future.wait([
      _secure.write(key: _kAccessToken, value: accessToken),
      _secure.write(key: _kRefreshToken, value: refreshToken),
    ]);
  }

  Future<String?> get accessToken => _secure.read(key: _kAccessToken);
  Future<String?> get refreshToken => _secure.read(key: _kRefreshToken);

  Future<SessionData?> loadSession() async {
    final access = await accessToken;
    final refresh = await refreshToken;
    if (access == null || refresh == null) return null;
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_kUserId);
    final username = prefs.getString(_kUsername);
    final role = prefs.getString(_kRole);
    if (userId == null || username == null || role == null) return null;
    return SessionData(
      accessToken: access,
      refreshToken: refresh,
      userId: userId,
      username: username,
      role: role,
      schoolId: prefs.getInt(_kSchoolId),
      schoolName: prefs.getString(_kSchoolName),
    );
  }

  Future<void> saveStaffId(int staffId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStaffId, staffId);
  }

  Future<int?> loadStaffId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kStaffId);
  }

  Future<void> clear() async {
    await Future.wait([
      _secure.delete(key: _kAccessToken),
      _secure.delete(key: _kRefreshToken),
    ]);
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.remove(_kUserId),
      prefs.remove(_kUsername),
      prefs.remove(_kRole),
      prefs.remove(_kSchoolId),
      prefs.remove(_kSchoolName),
      prefs.remove(_kStaffId),
    ]);
  }
}
