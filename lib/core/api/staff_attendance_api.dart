import 'package:dio/dio.dart';

import '../models/staff_attendance_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class StaffAttendanceApi {
  StaffAttendanceApi(this._client);
  final ApiClient _client;

  Future<DeviceRegisterResult> registerDevice(String deviceId) async {
    final response = await _client.raw.post(
      '/api/v1/staff/devices/register',
      data: {'deviceId': deviceId},
    );
    return DeviceRegisterResult.fromJson(response.data as Map<String, dynamic>);
  }

  /// Returns null if this staff member has not registered a device yet
  /// (the backend answers 404, which DioException surfaces as a 404
  /// response rather than throwing before we get to check it).
  Future<StaffDevice?> myDevice() async {
    try {
      final response = await _client.raw.get('/api/v1/staff/devices/me');
      return StaffDevice.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<StaffAttendanceRecord> checkIn({
    required String deviceId,
    required String wifiBssid,
    String? biometricSecret,
    String? password,
  }) async {
    final response = await _client.raw.post(
      '/api/v1/staff-attendance/check-in',
      data: {
        'deviceId': deviceId,
        'wifiBssid': wifiBssid,
        if (biometricSecret != null) 'biometricSecret': biometricSecret,
        if (password != null) 'password': password,
      },
    );
    return StaffAttendanceRecord.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PageResult<StaffAttendanceRecord>> myAttendance({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/staff-attendance/my',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(
      response.data as Map<String, dynamic>,
      (json) => StaffAttendanceRecord.fromJson(json),
    );
  }
}
