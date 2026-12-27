/// A class/section/subject combination a teacher is assigned to teach,
/// from GET /api/v1/teacher-subject-assignments/teacher/{teacherId}.
class TeacherSubjectAssignment {
  final int id;
  final int academicYearId;
  final String academicYearName;
  final int classId;
  final String className;
  final int sectionId;
  final String sectionName;
  final int subjectId;
  final String subjectName;

  TeacherSubjectAssignment({
    required this.id,
    required this.academicYearId,
    required this.academicYearName,
    required this.classId,
    required this.className,
    required this.sectionId,
    required this.sectionName,
    required this.subjectId,
    required this.subjectName,
  });

  String get label => '$className - $sectionName ($subjectName)';

  factory TeacherSubjectAssignment.fromJson(Map<String, dynamic> json) {
    return TeacherSubjectAssignment(
      id: json['id'] as int,
      academicYearId: json['academicYearId'] as int,
      academicYearName: json['academicYearName'] as String? ?? '',
      classId: json['classId'] as int,
      className: json['className'] as String? ?? '',
      sectionId: json['sectionId'] as int,
      sectionName: json['sectionName'] as String? ?? '',
      subjectId: json['subjectId'] as int,
      subjectName: json['subjectName'] as String? ?? '',
    );
  }
}

class TimetableEntry {
  final int id;
  final String className;
  final String sectionName;
  final String subjectName;
  final String teacherName;
  final String dayOfWeek;
  final int periodNumber;
  final String startTime;
  final String endTime;
  final String? roomNumber;

  TimetableEntry({
    required this.id,
    required this.className,
    required this.sectionName,
    required this.subjectName,
    required this.teacherName,
    required this.dayOfWeek,
    required this.periodNumber,
    required this.startTime,
    required this.endTime,
    this.roomNumber,
  });

  factory TimetableEntry.fromJson(Map<String, dynamic> json) {
    return TimetableEntry(
      id: json['id'] as int,
      className: json['className'] as String? ?? '',
      sectionName: json['sectionName'] as String? ?? '',
      subjectName: json['subjectName'] as String? ?? '',
      teacherName: json['teacherName'] as String? ?? '',
      dayOfWeek: json['dayOfWeek'] as String? ?? '',
      periodNumber: json['periodNumber'] as int? ?? 0,
      startTime: json['startTime'] as String? ?? '',
      endTime: json['endTime'] as String? ?? '',
      roomNumber: json['roomNumber'] as String?,
    );
  }
}

/// A student's roll in a class/section for one academic year.
/// `id` here is the studentClassAssignmentId attendance calls are keyed by.
class StudentClassAssignment {
  final int id;
  final int studentId;
  final String studentName;
  final String? rollNo;

  StudentClassAssignment({
    required this.id,
    required this.studentId,
    required this.studentName,
    this.rollNo,
  });

  factory StudentClassAssignment.fromJson(Map<String, dynamic> json) {
    return StudentClassAssignment(
      id: json['id'] as int,
      studentId: json['studentId'] as int,
      studentName: json['studentName'] as String? ?? '',
      rollNo: json['rollNo']?.toString(),
    );
  }
}

const List<String> weekDays = [
  'MONDAY',
  'TUESDAY',
  'WEDNESDAY',
  'THURSDAY',
  'FRIDAY',
  'SATURDAY',
  'SUNDAY',
];
