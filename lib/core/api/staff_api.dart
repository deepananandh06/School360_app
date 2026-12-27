import '../models/staff_models.dart';
import 'api_client.dart';

class StaffApi {
  StaffApi(this._client);
  final ApiClient _client;

  /// There is no "my staff profile" endpoint on the backend (same gap the
  /// web app works around in src/hooks/useLinkedStaffId.ts): a logged-in
  /// TEACHING/NON_TEACHING user has to be matched against the staff roster
  /// by employeeCode == username, with a manual picker as fallback.
  Future<PageResult<StaffSummary>> byType(String staffType, {int page = 0, int size = 200}) async {
    final response = await _client.raw.get(
      '/api/v1/staff/type/$staffType',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(
      response.data as Map<String, dynamic>,
      (json) => StaffSummary.fromJson(json),
    );
  }
}
