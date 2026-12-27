class StudentMark {
  final int id;
  final int? studentId;
  final String? studentName;
  final String subjectName;
  final double marksObtained;
  final double? maxMarks;
  final double? passMarks;
  final String? grade;
  final String? result;
  final String? remarks;

  StudentMark({
    required this.id,
    this.studentId,
    this.studentName,
    required this.subjectName,
    required this.marksObtained,
    this.maxMarks,
    this.passMarks,
    this.grade,
    this.result,
    this.remarks,
  });

  factory StudentMark.fromJson(Map<String, dynamic> json) {
    return StudentMark(
      id: json['id'] as int,
      studentId: json['studentId'] as int?,
      studentName: json['studentName'] as String?,
      subjectName: json['subjectName'] as String? ?? '',
      marksObtained: (json['marksObtained'] as num?)?.toDouble() ?? 0,
      maxMarks: (json['maxMarks'] as num?)?.toDouble(),
      passMarks: (json['passMarks'] as num?)?.toDouble(),
      grade: json['grade'] as String?,
      result: json['result'] as String?,
      remarks: json['remarks'] as String?,
    );
  }
}

/// One student's mark row for a class-subject exam, used while a teacher
/// is entering/editing marks (mirrors AttendanceRecord's roster-merge
/// pattern: there is no "roster for this exam subject" endpoint, so the
/// class roster and any already-entered marks are merged client-side).
class StudentMarkEntry {
  final int? markId;
  final int studentId;
  final String studentName;
  final String? rollNumber;
  double marksObtained;
  String? remarks;

  StudentMarkEntry({
    this.markId,
    required this.studentId,
    required this.studentName,
    this.rollNumber,
    this.marksObtained = 0,
    this.remarks,
  });
}

class ReportCard {
  final String studentName;
  final String examName;
  final List<StudentMark> subjects;
  final double totalMarksObtained;
  final double totalMaxMarks;
  final double percentage;
  final String? overallResult;

  ReportCard({
    required this.studentName,
    required this.examName,
    required this.subjects,
    required this.totalMarksObtained,
    required this.totalMaxMarks,
    required this.percentage,
    this.overallResult,
  });

  factory ReportCard.fromJson(Map<String, dynamic> json) {
    return ReportCard(
      studentName: json['studentName'] as String? ?? '',
      examName: json['examName'] as String? ?? '',
      subjects: (json['subjects'] as List<dynamic>? ?? [])
          .map((e) => StudentMark.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalMarksObtained: (json['totalMarksObtained'] as num?)?.toDouble() ?? 0,
      totalMaxMarks: (json['totalMaxMarks'] as num?)?.toDouble() ?? 0,
      percentage: (json['percentage'] as num?)?.toDouble() ?? 0,
      overallResult: json['overallResult'] as String?,
    );
  }
}
