import '../models/fee_models.dart';
import 'api_client.dart';

class FeeApi {
  FeeApi(this._client);
  final ApiClient _client;

  Future<List<StudentFeeAssignment>> pendingFees(int studentId) async {
    final response = await _client.raw.get('/api/v1/student-fees/student/$studentId/pending');
    return (response.data as List<dynamic>)
        .map((e) => StudentFeeAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<StudentFeeAssignment>> allFees(int studentId, {int page = 0, int size = 50}) async {
    final response = await _client.raw.get(
      '/api/v1/student-fees/student/$studentId',
      queryParameters: {'page': page, 'size': size},
    );
    final content = (response.data as Map<String, dynamic>)['content'] as List<dynamic>? ?? [];
    return content.map((e) => StudentFeeAssignment.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<List<FeePayment>> payments(int assignmentId) async {
    final response = await _client.raw.get('/api/v1/fee-payments/assignment/$assignmentId');
    return (response.data as List<dynamic>)
        .map((e) => FeePayment.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
