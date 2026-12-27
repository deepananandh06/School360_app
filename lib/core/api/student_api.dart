import '../models/student_models.dart';
import 'api_client.dart';

class StudentApi {
  StudentApi(this._client);
  final ApiClient _client;

  /// Resolved entirely server-side from the logged-in user's linked Parent
  /// row -- no parentId needed from the client.
  Future<List<StudentSummary>> myChildren() async {
    final response = await _client.raw.get('/api/v1/students/my-children');
    return (response.data as List<dynamic>)
        .map((e) => StudentSummary.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
