import '../models/payment_models.dart';
import 'api_client.dart';

class PaymentApi {
  PaymentApi(this._client);
  final ApiClient _client;

  Future<RazorpayOrder> createOrder({required int studentFeeAssignmentId, required double amount}) async {
    final response = await _client.raw.post(
      '/api/v1/payments/razorpay/orders',
      data: {'studentFeeAssignmentId': studentFeeAssignmentId, 'amount': amount},
    );
    return RazorpayOrder.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> verify({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) {
    return _client.raw.post(
      '/api/v1/payments/razorpay/verify',
      data: {
        'razorpayOrderId': razorpayOrderId,
        'razorpayPaymentId': razorpayPaymentId,
        'razorpaySignature': razorpaySignature,
      },
    );
  }
}
