class Exam {
  final int id;
  final String name;
  final String examType;
  final DateTime startDate;
  final DateTime endDate;

  Exam({
    required this.id,
    required this.name,
    required this.examType,
    required this.startDate,
    required this.endDate,
  });

  String get typeLabel => examType.replaceAll('_', ' ');

  factory Exam.fromJson(Map<String, dynamic> json) {
    return Exam(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      examType: json['examType'] as String? ?? '',
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
    );
  }
}

class ExamSubject {
  final int id;
  final int examId;
  final int classId;
  final String className;
  final int subjectId;
  final String subjectName;
  final int? maxMarks;

  ExamSubject({
    required this.id,
    required this.examId,
    required this.classId,
    required this.className,
    required this.subjectId,
    required this.subjectName,
    this.maxMarks,
  });

  factory ExamSubject.fromJson(Map<String, dynamic> json) {
    return ExamSubject(
      id: json['id'] as int,
      examId: json['examId'] as int,
      classId: json['classId'] as int? ?? 0,
      className: json['className'] as String? ?? '',
      subjectId: json['subjectId'] as int? ?? 0,
      subjectName: json['subjectName'] as String? ?? '',
      maxMarks: json['maxMarks'] as int?,
    );
  }
}
