import '../models/notification_models.dart';
import '../models/staff_models.dart';
import 'api_client.dart';

class NotificationApi {
  NotificationApi(this._client);
  final ApiClient _client;

  Future<PageResult<AppNotification>> myNotifications({int page = 0, int size = 20}) async {
    final response = await _client.raw.get(
      '/api/v1/notifications',
      queryParameters: {'page': page, 'size': size},
    );
    return PageResult.fromJson(response.data as Map<String, dynamic>, (json) => AppNotification.fromJson(json));
  }

  Future<int> unreadCount() async {
    final response = await _client.raw.get('/api/v1/notifications/unread-count');
    return (response.data as num).toInt();
  }

  Future<void> markAsRead(int id) {
    return _client.raw.patch('/api/v1/notifications/$id/read');
  }

  Future<void> markAllAsRead() {
    return _client.raw.patch('/api/v1/notifications/read-all');
  }
}
