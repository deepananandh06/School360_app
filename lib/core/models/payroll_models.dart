enum PayrollStatus { pending, paid, cancelled }

extension PayrollStatusApi on PayrollStatus {
  String get label {
    switch (this) {
      case PayrollStatus.pending:
        return 'Pending';
      case PayrollStatus.paid:
        return 'Paid';
      case PayrollStatus.cancelled:
        return 'Cancelled';
    }
  }

  static PayrollStatus fromApi(String value) {
    switch (value) {
      case 'PAID':
        return PayrollStatus.paid;
      case 'CANCELLED':
        return PayrollStatus.cancelled;
      default:
        return PayrollStatus.pending;
    }
  }
}

/// One month's payslip, generated from the staff member's salary
/// structure. There is no app-facing endpoint for the salary structure
/// itself (SALARY_STRUCTURE is admin/HR only) -- this payslip breakdown
/// is how a teacher/staff member actually sees their pay components.
class Payslip {
  final int id;
  final int payMonth;
  final int payYear;
  final double basicSalary;
  final double hra;
  final double da;
  final double conveyanceAllowance;
  final double medicalAllowance;
  final double otherAllowances;
  final double providentFund;
  final double professionalTax;
  final double otherDeductions;
  final double grossSalary;
  final double totalDeductions;
  final double netSalary;
  final PayrollStatus status;
  final DateTime? paidOn;
  final String? paymentMode;
  final String? transactionRef;
  final String? remarks;

  Payslip({
    required this.id,
    required this.payMonth,
    required this.payYear,
    required this.basicSalary,
    required this.hra,
    required this.da,
    required this.conveyanceAllowance,
    required this.medicalAllowance,
    required this.otherAllowances,
    required this.providentFund,
    required this.professionalTax,
    required this.otherDeductions,
    required this.grossSalary,
    required this.totalDeductions,
    required this.netSalary,
    required this.status,
    this.paidOn,
    this.paymentMode,
    this.transactionRef,
    this.remarks,
  });

  static double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

  factory Payslip.fromJson(Map<String, dynamic> json) {
    return Payslip(
      id: json['id'] as int,
      payMonth: json['payMonth'] as int? ?? 1,
      payYear: json['payYear'] as int? ?? DateTime.now().year,
      basicSalary: _num(json['basicSalary']),
      hra: _num(json['hra']),
      da: _num(json['da']),
      conveyanceAllowance: _num(json['conveyanceAllowance']),
      medicalAllowance: _num(json['medicalAllowance']),
      otherAllowances: _num(json['otherAllowances']),
      providentFund: _num(json['providentFund']),
      professionalTax: _num(json['professionalTax']),
      otherDeductions: _num(json['otherDeductions']),
      grossSalary: _num(json['grossSalary']),
      totalDeductions: _num(json['totalDeductions']),
      netSalary: _num(json['netSalary']),
      status: PayrollStatusApi.fromApi(json['status'] as String? ?? 'PENDING'),
      paidOn: json['paidOn'] != null ? DateTime.tryParse(json['paidOn'] as String) : null,
      paymentMode: json['paymentMode'] as String?,
      transactionRef: json['transactionRef'] as String?,
      remarks: json['remarks'] as String?,
    );
  }
}

const List<String> monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
