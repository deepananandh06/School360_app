enum LeaveType { casual, sick, earned, other }

extension LeaveTypeApi on LeaveType {
  String get apiValue {
    switch (this) {
      case LeaveType.casual:
        return 'CASUAL';
      case LeaveType.sick:
        return 'SICK';
      case LeaveType.earned:
        return 'EARNED';
      case LeaveType.other:
        return 'OTHER';
    }
  }

  String get label {
    switch (this) {
      case LeaveType.casual:
        return 'Casual leave';
      case LeaveType.sick:
        return 'Sick leave';
      case LeaveType.earned:
        return 'Earned leave';
      case LeaveType.other:
        return 'Other';
    }
  }

  static LeaveType fromApi(String value) {
    switch (value) {
      case 'SICK':
        return LeaveType.sick;
      case 'EARNED':
        return LeaveType.earned;
      case 'OTHER':
        return LeaveType.other;
      default:
        return LeaveType.casual;
    }
  }
}

enum LeaveStatus { pending, approved, rejected, cancelled }

extension LeaveStatusApi on LeaveStatus {
  String get label {
    switch (this) {
      case LeaveStatus.pending:
        return 'Pending';
      case LeaveStatus.approved:
        return 'Approved';
      case LeaveStatus.rejected:
        return 'Rejected';
      case LeaveStatus.cancelled:
        return 'Cancelled';
    }
  }

  static LeaveStatus fromApi(String value) {
    switch (value) {
      case 'APPROVED':
        return LeaveStatus.approved;
      case 'REJECTED':
        return LeaveStatus.rejected;
      case 'CANCELLED':
        return LeaveStatus.cancelled;
      default:
        return LeaveStatus.pending;
    }
  }
}

class LeaveRequestRecord {
  final int id;
  final LeaveType leaveType;
  final DateTime fromDate;
  final DateTime toDate;
  final int numberOfDays;
  final String? reason;
  final LeaveStatus status;
  final String? reviewComment;
  final DateTime appliedAt;

  LeaveRequestRecord({
    required this.id,
    required this.leaveType,
    required this.fromDate,
    required this.toDate,
    required this.numberOfDays,
    this.reason,
    required this.status,
    this.reviewComment,
    required this.appliedAt,
  });

  factory LeaveRequestRecord.fromJson(Map<String, dynamic> json) {
    return LeaveRequestRecord(
      id: json['id'] as int,
      leaveType: LeaveTypeApi.fromApi(json['leaveType'] as String? ?? 'CASUAL'),
      fromDate: DateTime.parse(json['fromDate'] as String),
      toDate: DateTime.parse(json['toDate'] as String),
      numberOfDays: json['numberOfDays'] as int? ?? 0,
      reason: json['reason'] as String?,
      status: LeaveStatusApi.fromApi(json['status'] as String? ?? 'PENDING'),
      reviewComment: json['reviewComment'] as String?,
      appliedAt: DateTime.parse(json['appliedAt'] as String),
    );
  }
}
