import '../models/payroll_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class PayrollApi {
  PayrollApi(this._client);
  final ApiClient _client;

  Future<PageResult<Payslip>> myPayroll({int page = 0, int size = 12}) async {
    final response = await _client.raw.get(
      '/api/v1/payroll/my',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => Payslip.fromJson(json));
  }
}
