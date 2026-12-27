import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// A stable id for this install of the app, used as the backend's
/// "deviceId" for attendance self check-in. Generated once and kept in
/// secure storage: a fresh install (or clearing app data) produces a new
/// id, so a lost/wiped phone is naturally no longer the registered device
/// until it registers again.
class DeviceIdentity {
  DeviceIdentity._();

  static const _key = 'attendance_device_id';
  static const _storage = FlutterSecureStorage();

  static Future<String> getOrCreate() async {
    final existing = await _storage.read(key: _key);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = const Uuid().v4();
    await _storage.write(key: _key, value: generated);
    return generated;
  }
}

/// Holds the one-time device secret the backend returns at registration.
/// It is never shown in the UI; it only ever leaves this storage to be
/// sent as `biometricSecret` on a check-in, and only after the OS
/// biometric prompt succeeds -- that prompt is what actually stands in
/// for "the fingerprint matched" here, since the backend can only check
/// that the caller possesses this secret, not scan a fingerprint itself.
class AttendanceSecretStore {
  AttendanceSecretStore._();

  static const _key = 'attendance_device_secret';
  static const _storage = FlutterSecureStorage();

  static Future<void> save(String secret) => _storage.write(key: _key, value: secret);

  static Future<String?> read() => _storage.read(key: _key);

  static Future<void> clear() => _storage.delete(key: _key);
}
