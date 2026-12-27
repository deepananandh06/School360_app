enum AttendanceSession { morning, afternoon }

extension AttendanceSessionApi on AttendanceSession {
  String get apiValue => this == AttendanceSession.morning ? 'MORNING' : 'AFTERNOON';

  static AttendanceSession fromApi(String value) =>
      value == 'AFTERNOON' ? AttendanceSession.afternoon : AttendanceSession.morning;
}

enum AttendanceStatus { present, absent, late, halfDay }

extension AttendanceStatusApi on AttendanceStatus {
  String get apiValue {
    switch (this) {
      case AttendanceStatus.present:
        return 'PRESENT';
      case AttendanceStatus.absent:
        return 'ABSENT';
      case AttendanceStatus.late:
        return 'LATE';
      case AttendanceStatus.halfDay:
        return 'HALF_DAY';
    }
  }

  String get label {
    switch (this) {
      case AttendanceStatus.present:
        return 'Present';
      case AttendanceStatus.absent:
        return 'Absent';
      case AttendanceStatus.late:
        return 'Late';
      case AttendanceStatus.halfDay:
        return 'Half day';
    }
  }

  static AttendanceStatus fromApi(String value) {
    switch (value) {
      case 'ABSENT':
        return AttendanceStatus.absent;
      case 'LATE':
        return AttendanceStatus.late;
      case 'HALF_DAY':
        return AttendanceStatus.halfDay;
      default:
        return AttendanceStatus.present;
    }
  }
}

class AttendanceRecord {
  final int? attendanceId;
  final int studentClassAssignmentId;
  final String studentName;
  final String? rollNumber;
  AttendanceStatus status;
  String? remarks;

  AttendanceRecord({
    this.attendanceId,
    required this.studentClassAssignmentId,
    required this.studentName,
    this.rollNumber,
    this.status = AttendanceStatus.present,
    this.remarks,
  });

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      attendanceId: json['attendanceId'] as int?,
      studentClassAssignmentId: json['studentClassAssignmentId'] as int,
      studentName: json['studentName'] as String? ?? '',
      rollNumber: json['rollNumber']?.toString(),
      status: AttendanceStatusApi.fromApi(json['status'] as String? ?? 'PRESENT'),
      remarks: json['remarks'] as String?,
    );
  }

  Map<String, dynamic> toRequestJson() => {
        'studentClassAssignmentId': studentClassAssignmentId,
        'status': status.apiValue,
        if (remarks != null && remarks!.isNotEmpty) 'remarks': remarks,
      };
}

class AttendanceSummary {
  final int totalSessions;
  final int presentSessions;
  final int absentSessions;
  final int lateSessions;
  final int halfDaySessions;
  final double attendancePercentage;

  AttendanceSummary({
    required this.totalSessions,
    required this.presentSessions,
    required this.absentSessions,
    required this.lateSessions,
    required this.halfDaySessions,
    required this.attendancePercentage,
  });

  factory AttendanceSummary.fromJson(Map<String, dynamic> json) {
    return AttendanceSummary(
      totalSessions: json['totalSessions'] as int? ?? 0,
      presentSessions: json['presentSessions'] as int? ?? 0,
      absentSessions: json['absentSessions'] as int? ?? 0,
      lateSessions: json['lateSessions'] as int? ?? 0,
      halfDaySessions: json['halfDaySessions'] as int? ?? 0,
      attendancePercentage: (json['attendancePercentage'] as num?)?.toDouble() ?? 0,
    );
  }
}
