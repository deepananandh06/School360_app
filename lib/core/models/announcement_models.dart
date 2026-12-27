enum AnnouncementAudience { all, students, parents, teaching, nonTeaching, staff, myStudentsParents, selected }

extension AnnouncementAudienceApi on AnnouncementAudience {
  String get apiValue {
    switch (this) {
      case AnnouncementAudience.all:
        return 'ALL';
      case AnnouncementAudience.students:
        return 'STUDENTS';
      case AnnouncementAudience.parents:
        return 'PARENTS';
      case AnnouncementAudience.teaching:
        return 'TEACHING';
      case AnnouncementAudience.nonTeaching:
        return 'NON_TEACHING';
      case AnnouncementAudience.staff:
        return 'STAFF';
      case AnnouncementAudience.myStudentsParents:
        return 'MY_STUDENTS_PARENTS';
      case AnnouncementAudience.selected:
        return 'SELECTED';
    }
  }

  String get label {
    switch (this) {
      case AnnouncementAudience.all:
        return 'Everyone';
      case AnnouncementAudience.students:
        return 'Students';
      case AnnouncementAudience.parents:
        return 'Parents';
      case AnnouncementAudience.teaching:
        return 'Teaching staff';
      case AnnouncementAudience.nonTeaching:
        return 'Non-teaching staff';
      case AnnouncementAudience.staff:
        return 'All staff';
      case AnnouncementAudience.myStudentsParents:
        return 'My students\' parents';
      case AnnouncementAudience.selected:
        return 'Selected students';
    }
  }

  static AnnouncementAudience fromApi(String value) {
    switch (value) {
      case 'STUDENTS':
        return AnnouncementAudience.students;
      case 'PARENTS':
        return AnnouncementAudience.parents;
      case 'TEACHING':
        return AnnouncementAudience.teaching;
      case 'NON_TEACHING':
        return AnnouncementAudience.nonTeaching;
      case 'STAFF':
        return AnnouncementAudience.staff;
      case 'MY_STUDENTS_PARENTS':
        return AnnouncementAudience.myStudentsParents;
      case 'SELECTED':
        return AnnouncementAudience.selected;
      default:
        return AnnouncementAudience.all;
    }
  }
}

class Announcement {
  final int id;
  final String title;
  final String message;
  final AnnouncementAudience audience;
  final String? className;
  final DateTime publishedAt;

  Announcement({
    required this.id,
    required this.title,
    required this.message,
    required this.audience,
    this.className,
    required this.publishedAt,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id'] as int,
      title: json['title'] as String? ?? '',
      message: json['message'] as String? ?? '',
      audience: AnnouncementAudienceApi.fromApi(json['audience'] as String? ?? 'ALL'),
      className: json['className'] as String?,
      publishedAt: DateTime.parse(json['publishedAt'] as String),
    );
  }
}
