import '../models/message_models.dart';
import 'api_client.dart';

class MessageApi {
  MessageApi(this._client);
  final ApiClient _client;

  Future<List<ParentMessage>> forStudent(int studentId, {int page = 0, int size = 50}) async {
    final response = await _client.raw.get(
      '/api/v1/parent-messages/student/$studentId',
      queryParameters: {'page': page, 'size': size},
    );
    final content = (response.data as Map<String, dynamic>)['content'] as List<dynamic>? ?? [];
    return content.map((e) => ParentMessage.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<ParentMessage> send({required int studentId, String? subject, required String body}) async {
    final response = await _client.raw.post(
      '/api/v1/parent-messages',
      data: {'studentId': studentId, if (subject != null && subject.isNotEmpty) 'subject': subject, 'body': body},
    );
    return ParentMessage.fromJson(response.data as Map<String, dynamic>);
  }
}
