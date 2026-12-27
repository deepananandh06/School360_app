import '../models/announcement_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class AnnouncementApi {
  AnnouncementApi(this._client);
  final ApiClient _client;

  Future<PageResult<Announcement>> getAll({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/announcements',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => Announcement.fromJson(json));
  }

  Future<Announcement> create({
    required String title,
    required String message,
    required AnnouncementAudience audience,
    int? classId,
    bool sendEmail = false,
  }) async {
    final response = await _client.raw.post(
      '/api/v1/announcements',
      data: {
        'title': title,
        'message': message,
        'audience': audience.apiValue,
        if (classId != null) 'classId': classId,
        'sendEmail': sendEmail,
      },
    );
    return Announcement.fromJson(response.data as Map<String, dynamic>);
  }
}
