class Homework {
  final int id;
  final int academicYearId;
  final int classId;
  final String className;
  final int sectionId;
  final String sectionName;
  final int subjectId;
  final String subjectName;
  final String teacherName;
  final String title;
  final String? description;
  final DateTime dueDate;
  final DateTime postedAt;

  Homework({
    required this.id,
    required this.academicYearId,
    required this.classId,
    required this.className,
    required this.sectionId,
    required this.sectionName,
    required this.subjectId,
    required this.subjectName,
    required this.teacherName,
    required this.title,
    this.description,
    required this.dueDate,
    required this.postedAt,
  });

  factory Homework.fromJson(Map<String, dynamic> json) {
    return Homework(
      id: json['id'] as int,
      academicYearId: json['academicYearId'] as int? ?? 0,
      classId: json['classId'] as int? ?? 0,
      className: json['className'] as String? ?? '',
      sectionId: json['sectionId'] as int? ?? 0,
      sectionName: json['sectionName'] as String? ?? '',
      subjectId: json['subjectId'] as int? ?? 0,
      subjectName: json['subjectName'] as String? ?? '',
      teacherName: json['teacherName'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String?,
      dueDate: DateTime.parse(json['dueDate'] as String),
      postedAt: DateTime.parse(json['postedAt'] as String),
    );
  }
}
