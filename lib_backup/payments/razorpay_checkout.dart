import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../api/models.dart';

/// Opens the Razorpay Checkout sheet. Card and UPI details are entered in Razorpay's own UI,
/// so they never reach this app or the backend.
class RazorpayCheckout {
  RazorpayCheckout({required this.onSuccess, required this.onFailure});

  final void Function(PaymentSuccessResponse response) onSuccess;
  final void Function(PaymentFailureResponse response) onFailure;

  final Razorpay _razorpay = Razorpay();

  void open(PaymentSession session, {required String description}) {
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, onSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, onFailure);

    _razorpay.open({
      'key': session.keyId,
      'amount': session.amountInPaise,
      'currency': session.currency,
      'name': 'SAZ Fashion',
      'description': description,
      'order_id': session.providerOrderId,
      'theme': {'color': '#1F3A5F'},
    });
  }

  /// Removes the listeners. Call this when the screen that opened the sheet is disposed.
  void dispose() => _razorpay.clear();
}
