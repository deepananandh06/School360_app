import '../models/attendance_models.dart';
import 'api_client.dart';

class AttendanceApi {
  AttendanceApi(this._client);
  final ApiClient _client;

  Future<List<AttendanceRecord>> getClassAttendance({
    required int academicYearId,
    required int classId,
    required int sectionId,
    required DateTime date,
    required AttendanceSession session,
  }) async {
    final response = await _client.raw.get(
      '/api/attendance/class',
      queryParameters: {
        'academicYearId': academicYearId,
        'classId': classId,
        'sectionId': sectionId,
        'date': _dateOnly(date),
        'session': session.apiValue,
      },
    );
    final records = (response.data as Map<String, dynamic>)['records'] as List<dynamic>? ?? [];
    return records.map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<AttendanceRecord>> markAttendance({
    required DateTime date,
    required AttendanceSession session,
    required List<AttendanceRecord> records,
  }) async {
    final response = await _client.raw.post(
      '/api/attendance',
      data: {
        'attendanceDate': _dateOnly(date),
        'session': session.apiValue,
        'records': records.map((r) => r.toRequestJson()).toList(),
      },
    );
    return (response.data as List<dynamic>)
        .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AttendanceRecord> updateRecord({
    required int attendanceId,
    required AttendanceStatus status,
    String? remarks,
  }) async {
    final response = await _client.raw.put(
      '/api/attendance/$attendanceId',
      data: {'status': status.apiValue, if (remarks != null) 'remarks': remarks},
    );
    return AttendanceRecord.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AttendanceSummary> studentSummary({
    required int studentClassAssignmentId,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final response = await _client.raw.get(
      '/api/attendance/student/summary',
      queryParameters: {
        'studentClassAssignmentId': studentClassAssignmentId,
        'fromDate': _dateOnly(fromDate),
        'toDate': _dateOnly(toDate),
      },
    );
    return AttendanceSummary.fromJson(response.data as Map<String, dynamic>);
  }

  String _dateOnly(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}
