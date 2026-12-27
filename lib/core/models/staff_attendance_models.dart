enum StaffAttendanceStatus { present, absent, late, halfDay, onLeave }

extension StaffAttendanceStatusApi on StaffAttendanceStatus {
  String get apiValue {
    switch (this) {
      case StaffAttendanceStatus.present:
        return 'PRESENT';
      case StaffAttendanceStatus.absent:
        return 'ABSENT';
      case StaffAttendanceStatus.late:
        return 'LATE';
      case StaffAttendanceStatus.halfDay:
        return 'HALF_DAY';
      case StaffAttendanceStatus.onLeave:
        return 'ON_LEAVE';
    }
  }

  String get label {
    switch (this) {
      case StaffAttendanceStatus.present:
        return 'Present';
      case StaffAttendanceStatus.absent:
        return 'Absent';
      case StaffAttendanceStatus.late:
        return 'Late';
      case StaffAttendanceStatus.halfDay:
        return 'Half day';
      case StaffAttendanceStatus.onLeave:
        return 'On leave';
    }
  }

  static StaffAttendanceStatus fromApi(String value) {
    switch (value) {
      case 'ABSENT':
        return StaffAttendanceStatus.absent;
      case 'LATE':
        return StaffAttendanceStatus.late;
      case 'HALF_DAY':
        return StaffAttendanceStatus.halfDay;
      case 'ON_LEAVE':
        return StaffAttendanceStatus.onLeave;
      default:
        return StaffAttendanceStatus.present;
    }
  }
}

enum AttendanceMarkedVia { mobileSelf, webAdmin }

extension AttendanceMarkedViaApi on AttendanceMarkedVia {
  String get label => this == AttendanceMarkedVia.mobileSelf ? 'Self check-in' : 'Marked by admin';

  static AttendanceMarkedVia fromApi(String value) =>
      value == 'WEB_ADMIN' ? AttendanceMarkedVia.webAdmin : AttendanceMarkedVia.mobileSelf;
}

class DeviceRegisterResult {
  final String deviceId;
  final String deviceSecret;
  final DateTime registeredAt;

  DeviceRegisterResult({required this.deviceId, required this.deviceSecret, required this.registeredAt});

  factory DeviceRegisterResult.fromJson(Map<String, dynamic> json) {
    return DeviceRegisterResult(
      deviceId: json['deviceId'] as String,
      deviceSecret: json['deviceSecret'] as String,
      registeredAt: DateTime.parse(json['registeredAt'] as String),
    );
  }
}

class StaffDevice {
  final int staffId;
  final String deviceId;
  final DateTime registeredAt;
  final DateTime? lastUsedAt;

  StaffDevice({required this.staffId, required this.deviceId, required this.registeredAt, this.lastUsedAt});

  factory StaffDevice.fromJson(Map<String, dynamic> json) {
    return StaffDevice(
      staffId: json['staffId'] as int,
      deviceId: json['deviceId'] as String,
      registeredAt: DateTime.parse(json['registeredAt'] as String),
      lastUsedAt: json['lastUsedAt'] != null ? DateTime.parse(json['lastUsedAt'] as String) : null,
    );
  }
}

class StaffAttendanceRecord {
  final int id;
  final int staffId;
  final String staffName;
  final DateTime attendanceDate;
  final StaffAttendanceStatus status;
  final DateTime? checkInTime;
  final AttendanceMarkedVia markedVia;
  final String? remarks;

  StaffAttendanceRecord({
    required this.id,
    required this.staffId,
    required this.staffName,
    required this.attendanceDate,
    required this.status,
    this.checkInTime,
    required this.markedVia,
    this.remarks,
  });

  factory StaffAttendanceRecord.fromJson(Map<String, dynamic> json) {
    return StaffAttendanceRecord(
      id: json['id'] as int,
      staffId: json['staffId'] as int,
      staffName: json['staffName'] as String? ?? '',
      attendanceDate: DateTime.parse(json['attendanceDate'] as String),
      status: StaffAttendanceStatusApi.fromApi(json['status'] as String? ?? 'PRESENT'),
      checkInTime: json['checkInTime'] != null ? DateTime.parse(json['checkInTime'] as String) : null,
      markedVia: AttendanceMarkedViaApi.fromApi(json['markedVia'] as String? ?? 'MOBILE_SELF'),
      remarks: json['remarks'] as String?,
    );
  }
}
