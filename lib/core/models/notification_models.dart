enum AppNotificationType { announcement, feeReminder, examResult, attendanceAlert, dailyDigest, substituteAssignment, general }

extension AppNotificationTypeApi on AppNotificationType {
  static AppNotificationType fromApi(String value) {
    switch (value) {
      case 'ANNOUNCEMENT':
        return AppNotificationType.announcement;
      case 'FEE_REMINDER':
        return AppNotificationType.feeReminder;
      case 'EXAM_RESULT':
        return AppNotificationType.examResult;
      case 'ATTENDANCE_ALERT':
        return AppNotificationType.attendanceAlert;
      case 'DAILY_DIGEST':
        return AppNotificationType.dailyDigest;
      case 'SUBSTITUTE_ASSIGNMENT':
        return AppNotificationType.substituteAssignment;
      default:
        return AppNotificationType.general;
    }
  }
}

class AppNotification {
  final int id;
  final String title;
  final String message;
  final AppNotificationType type;
  final bool isRead;
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.isRead,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      type: AppNotificationTypeApi.fromApi(json['type'] as String? ?? 'GENERAL'),
      isRead: json['isRead'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
