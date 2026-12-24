import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../api/api_client.dart';
import '../api/api_services.dart';
import '../api/models.dart';
import '../payments/razorpay_checkout.dart';
import '../ui/common.dart';
import 'order_detail_screen.dart';

/// Chooses a delivery address, places the order, and opens Razorpay Checkout.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.total});

  final double total;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // One key per checkout attempt. A retry after a network error reuses it, so the server
  // returns the same order instead of creating a second one.
  final String _idempotencyKey = DateTime.now().microsecondsSinceEpoch.toString();

  late Future<List<Address>> _addresses;
  int? _selectedAddressId;
  bool _placing = false;
  RazorpayCheckout? _razorpay;

  @override
  void initState() {
    super.initState();
    _addresses = _load();
  }

  @override
  void dispose() {
    _razorpay?.dispose();
    super.dispose();
  }

  Future<List<Address>> _load() => context.read<Services>().customer.addresses();

  void _reloadAddresses() => setState(() => _addresses = _load());

  /// The chosen address, or the default one if the user hasn't picked anything.
  int _chosenId(List<Address> addresses) =>
      _selectedAddressId ??
      addresses.firstWhere((a) => a.defaultAddress, orElse: () => addresses.first).id;

  Future<void> _addAddress() async {
    final line1 = TextEditingController();
    final city = TextEditingController();
    final stateName = TextEditingController();
    final postal = TextEditingController();

    final save = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('New address'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: line1, decoration: const InputDecoration(labelText: 'Address line')),
              TextField(controller: city, decoration: const InputDecoration(labelText: 'City')),
              TextField(controller: stateName, decoration: const InputDecoration(labelText: 'State (optional)')),
              TextField(
                controller: postal,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'PIN code'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (save == true) {
      try {
        await context.read<Services>().customer.addAddress(
              line1: line1.text.trim(),
              city: city.text.trim(),
              state: stateName.text.trim(),
              postalCode: postal.text.trim(),
              country: 'IN',
            );
        if (mounted) _reloadAddresses();
      } on ApiException catch (e) {
        if (mounted) showMessage(context, e.message);
      }
    }

    line1.dispose();
    city.dispose();
    stateName.dispose();
    postal.dispose();
  }

  Future<void> _placeOrder(int addressId) async {
    final services = context.read<Services>();
    setState(() => _placing = true);
    try {
      final result = await services.checkout.place(
        addressId: addressId,
        idempotencyKey: _idempotencyKey,
      );
      if (!mounted) return;

      final payment = result.payment;
      if (payment == null) {
        // The order already exists from an earlier attempt, so payment is not opened again.
        _openOrder(result.orderId, awaitPayment: false);
        return;
      }
      _openRazorpay(services, result.orderId, payment);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }

  void _openRazorpay(Services services, int orderId, PaymentSession payment) {
    _razorpay?.dispose();
    _razorpay = RazorpayCheckout(
      onSuccess: (response) => _onPaymentSuccess(services, orderId, response),
      onFailure: _onPaymentFailure,
    );
    _razorpay!.open(payment, description: 'SAZ Fashion order #$orderId');
  }

  Future<void> _onPaymentSuccess(
    Services services,
    int orderId,
    PaymentSuccessResponse response,
  ) async {
    try {
      final verified = await services.payments.verify(
        orderId: response.orderId ?? '',
        paymentId: response.paymentId ?? '',
        signature: response.signature ?? '',
      );
      if (!mounted) return;
      if (!verified) {
        showMessage(context, 'Payment could not be verified. Please contact support.');
        return;
      }
      // The order is marked paid by the server's webhook, so the detail screen waits for it.
      _openOrder(orderId, awaitPayment: true);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  void _onPaymentFailure(PaymentFailureResponse response) {
    if (!mounted) return;
    showMessage(
      context,
      'Payment was not completed. You can cancel this order from My orders.',
    );
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _openOrder(int orderId, {required bool awaitPayment}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(orderId: orderId, awaitPayment: awaitPayment),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: FutureBuilder<List<Address>>(
        future: _addresses,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(message: errorText(snapshot.error), onRetry: _reloadAddresses);
          }

          final addresses = snapshot.data!;
          final chosen = addresses.isEmpty ? null : _chosenId(addresses);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: addresses.isEmpty
                    ? const Center(child: Text('Add a delivery address to continue'))
                    : ListView(
                        padding: const EdgeInsets.all(12),
                        children: [
                          for (final address in addresses)
                            ListTile(
                              leading: Icon(
                                address.id == chosen
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                              ),
                              title: Text(address.line1),
                              subtitle: Text('${address.city} ${address.postalCode}'),
                              onTap: () => setState(() => _selectedAddressId = address.id),
                            ),
                        ],
                      ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: OutlinedButton.icon(
                  onPressed: _addAddress,
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Add address'),
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: (chosen == null || _placing) ? null : () => _placeOrder(chosen),
                    child: _placing
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('Pay ${formatMoney(widget.total)}'),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
