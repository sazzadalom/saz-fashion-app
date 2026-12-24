import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../api/api_client.dart';

final _money = NumberFormat.currency(locale: 'en_IN', symbol: '₹');

String formatMoney(num amount) => _money.format(amount);

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Converts any error into a message the user can read.
String errorText(Object? error) => error is ApiException
    ? error.message
    : 'Something went wrong. Please try again.';

/// Human-readable label for an order status.
String statusLabel(String status) => switch (status) {
      'PENDING_PAYMENT' => 'Awaiting payment',
      'PAID' => 'Paid',
      'SHIPPED' => 'Shipped',
      'CANCELLED' => 'Cancelled',
      _ => status,
    };

/// Error message with a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
