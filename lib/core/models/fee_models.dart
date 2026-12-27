class StudentFeeAssignment {
  final int id;
  final String feeType;
  final double amountDue;
  final double discountAmount;
  final double netAmount;
  final double amountPaid;
  final double balance;
  final String status;
  final String? dueDate;

  StudentFeeAssignment({
    required this.id,
    required this.feeType,
    required this.amountDue,
    required this.discountAmount,
    required this.netAmount,
    required this.amountPaid,
    required this.balance,
    required this.status,
    this.dueDate,
  });

  factory StudentFeeAssignment.fromJson(Map<String, dynamic> json) {
    return StudentFeeAssignment(
      id: json['id'] as int,
      feeType: json['feeType'] as String? ?? '',
      amountDue: (json['amountDue'] as num?)?.toDouble() ?? 0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0,
      netAmount: (json['netAmount'] as num?)?.toDouble() ?? 0,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0,
      balance: (json['balance'] as num?)?.toDouble() ?? 0,
      status: json['status'] as String? ?? '',
      dueDate: json['dueDate'] as String?,
    );
  }
}

class FeePayment {
  final int id;
  final double amountPaid;
  final String paymentDate;
  final String paymentMode;
  final String? transactionRef;
  final String? receiptNumber;
  final double balanceAfterPayment;

  FeePayment({
    required this.id,
    required this.amountPaid,
    required this.paymentDate,
    required this.paymentMode,
    this.transactionRef,
    this.receiptNumber,
    required this.balanceAfterPayment,
  });

  factory FeePayment.fromJson(Map<String, dynamic> json) {
    return FeePayment(
      id: json['id'] as int,
      amountPaid: (json['amountPaid'] as num?)?.toDouble() ?? 0,
      paymentDate: json['paymentDate'] as String? ?? '',
      paymentMode: json['paymentMode'] as String? ?? '',
      transactionRef: json['transactionRef'] as String?,
      receiptNumber: json['receiptNumber'] as String?,
      balanceAfterPayment: (json['balanceAfterPayment'] as num?)?.toDouble() ?? 0,
    );
  }
}
