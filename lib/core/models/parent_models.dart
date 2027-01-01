/// Class or section, as used by the parent's class picker.
class NamedRef {
  final int id;
  final String name;
  final int? academicYearId;
  final String? academicYearName;

  NamedRef({required this.id, required this.name, this.academicYearId, this.academicYearName});

  factory NamedRef.fromJson(Map<String, dynamic> json) => NamedRef(
        id: json['id'] as int,
        name: json['name'] as String? ?? '',
        academicYearId: json['academicYearId'] as int?,
        academicYearName: json['academicYearName'] as String?,
      );
}

class BookIssue {
  final int id;
  final String bookTitle;
  final String issuedDate;
  final String dueDate;
  final String? returnedDate;
  final String status;
  final bool overdue;
  final double? fineAmount;

  BookIssue({
    required this.id,
    required this.bookTitle,
    required this.issuedDate,
    required this.dueDate,
    this.returnedDate,
    required this.status,
    required this.overdue,
    this.fineAmount,
  });

  factory BookIssue.fromJson(Map<String, dynamic> json) => BookIssue(
        id: json['id'] as int,
        bookTitle: json['bookTitle'] as String? ?? '',
        issuedDate: json['issuedDate'] as String? ?? '',
        dueDate: json['dueDate'] as String? ?? '',
        returnedDate: json['returnedDate'] as String?,
        status: json['status'] as String? ?? '',
        overdue: json['overdue'] as bool? ?? false,
        fineAmount: (json['fineAmount'] as num?)?.toDouble(),
      );
}

class TransportAssignment {
  final String routeName;
  final String vehicleNumber;
  final String? pickupPoint;
  final String? dropPoint;

  TransportAssignment({required this.routeName, required this.vehicleNumber, this.pickupPoint, this.dropPoint});

  factory TransportAssignment.fromJson(Map<String, dynamic> json) => TransportAssignment(
        routeName: json['routeName'] as String? ?? '',
        vehicleNumber: json['vehicleRegistrationNumber'] as String? ?? '',
        pickupPoint: json['pickupPoint'] as String?,
        dropPoint: json['dropPoint'] as String?,
      );
}

class GatePass {
  final int id;
  final String reason;
  final DateTime pickupTime;
  final String status;
  final String? remarks;

  GatePass({required this.id, required this.reason, required this.pickupTime, required this.status, this.remarks});

  bool get canCancel => status == 'PENDING' || status == 'APPROVED';

  factory GatePass.fromJson(Map<String, dynamic> json) => GatePass(
        id: json['id'] as int,
        reason: json['reason'] as String? ?? '',
        pickupTime: DateTime.parse(json['pickupTime'] as String),
        status: json['status'] as String? ?? '',
        remarks: json['remarks'] as String?,
      );
}

class AttendanceDay {
  final String date;
  final String session;
  final String status;

  AttendanceDay({required this.date, required this.session, required this.status});

  factory AttendanceDay.fromJson(Map<String, dynamic> json) => AttendanceDay(
        date: json['attendanceDate'] as String? ?? '',
        session: json['session'] as String? ?? '',
        status: json['status'] as String? ?? '',
      );
}
