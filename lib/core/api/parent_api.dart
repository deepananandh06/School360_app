import 'package:dio/dio.dart';

import '../models/parent_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

/// The parent-only screens: class picker, attendance history, library,
/// transport and gate passes. The backend limits each to the parent's own
/// children.
class ParentApi {
  ParentApi(this._client);
  final ApiClient _client;

  Future<List<NamedRef>> classes() => _refs('/api/v1/classes');
  Future<List<NamedRef>> sections(int classId) => _refs('/api/v1/sections/$classId');

  Future<List<NamedRef>> _refs(String path) async {
    final response = await _client.raw.get(path, queryParameters: {'size': 200});
    return ((response.data as Map<String, dynamic>)['content'] as List<dynamic>? ?? [])
        .map((e) => NamedRef.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<AttendanceDay>> attendanceHistory({
    required int studentClassAssignmentId,
    required DateTime fromDate,
    required DateTime toDate,
  }) async {
    final response = await _client.raw.get(
      '/api/attendance/student',
      queryParameters: {
        'studentClassAssignmentId': studentClassAssignmentId,
        'fromDate': _dateOnly(fromDate),
        'toDate': _dateOnly(toDate),
      },
    );
    return (response.data as List<dynamic>).map((e) => AttendanceDay.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<PageResult<BookIssue>> bookIssues(int studentId, {int page = 0}) async {
    final response = await _client.raw.get(
      '/api/v1/book-issues/student/$studentId',
      queryParameters: {'page': page, 'size': 20},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, BookIssue.fromJson);
  }

  /// Null when the child has no transport route (the backend answers 404).
  Future<TransportAssignment?> transport(int studentId) async {
    try {
      final response = await _client.raw.get('/api/v1/transport/assignments/student/$studentId');
      return TransportAssignment.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<PageResult<GatePass>> gatePasses(int studentId, {int page = 0}) async {
    final response = await _client.raw.get(
      '/api/v1/gate-passes/student/$studentId',
      queryParameters: {'page': page, 'size': 20, 'sort': 'pickupTime,desc'},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, GatePass.fromJson);
  }

  Future<void> requestGatePass({required int studentId, required String reason, required DateTime pickupTime}) {
    return _client.raw.post(
      '/api/v1/gate-passes',
      // LocalDateTime on the backend: no zone suffix.
      data: {'studentId': studentId, 'reason': reason, 'pickupTime': pickupTime.toIso8601String().split('.').first},
    );
  }

  Future<void> cancelGatePass(int id) => _client.raw.put('/api/v1/gate-passes/$id/cancel');

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
