import '../models/leave_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class LeaveApi {
  LeaveApi(this._client);
  final ApiClient _client;

  Future<LeaveRequestRecord> apply({
    required LeaveType leaveType,
    required DateTime fromDate,
    required DateTime toDate,
    String? reason,
  }) async {
    final response = await _client.raw.post(
      '/api/v1/leave-requests',
      data: {
        'leaveType': leaveType.apiValue,
        'fromDate': _dateOnly(fromDate),
        'toDate': _dateOnly(toDate),
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return LeaveRequestRecord.fromJson(response.data as Map<String, dynamic>);
  }

  Future<PageResult<LeaveRequestRecord>> myLeaves({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/leave-requests/my',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => LeaveRequestRecord.fromJson(json));
  }

  Future<void> cancel(int id) {
    return _client.raw.delete('/api/v1/leave-requests/$id');
  }

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
