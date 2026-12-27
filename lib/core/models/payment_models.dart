/// A Razorpay order created server-side for one pending student fee.
/// `razorpayKeyId` is the publishable checkout key -- the app never needs
/// to call the (admin-only) payment-settings endpoint to get it.
class RazorpayOrder {
  final String orderId;
  final int amountInPaise;
  final String currency;
  final String razorpayKeyId;
  final int studentFeeAssignmentId;

  RazorpayOrder({
    required this.orderId,
    required this.amountInPaise,
    required this.currency,
    required this.razorpayKeyId,
    required this.studentFeeAssignmentId,
  });

  factory RazorpayOrder.fromJson(Map<String, dynamic> json) {
    return RazorpayOrder(
      orderId: json['orderId'] as String,
      amountInPaise: (json['amountInPaise'] as num).toInt(),
      currency: json['currency'] as String? ?? 'INR',
      razorpayKeyId: json['razorpayKeyId'] as String,
      studentFeeAssignmentId: (json['studentFeeAssignmentId'] as num).toInt(),
    );
  }
}
