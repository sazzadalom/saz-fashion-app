import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/api_services.dart';
import '../api/models.dart';
import '../ui/common.dart';

/// Shows one order. After payment, it polls until the webhook marks the order paid.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId, this.awaitPayment = false});

  final int orderId;

  /// True right after payment, while the server confirms it through the webhook.
  final bool awaitPayment;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  static const _pollAttempts = 15;
  static const _pollInterval = Duration(seconds: 2);

  Order? _order;
  Object? _error;
  bool _loading = true;
  bool _confirming = false;

  @override
  void initState() {
    super.initState();
    _load().then((_) {
      if (widget.awaitPayment) _waitForPayment();
    });
  }

  Future<void> _load() async {
    try {
      final order = await context.read<Services>().orders.get(widget.orderId);
      if (mounted) {
        setState(() {
          _order = order;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _waitForPayment() async {
    setState(() => _confirming = true);
    for (var attempt = 0; attempt < _pollAttempts && mounted; attempt++) {
      await Future.delayed(_pollInterval);
      await _load();
      if (!mounted || _order == null || !_order!.isAwaitingPayment) break;
    }
    if (mounted) setState(() => _confirming = false);
  }

  Future<void> _cancel() async {
    try {
      final order = await context.read<Services>().orders.cancel(widget.orderId);
      if (mounted) {
        setState(() => _order = order);
        showMessage(context, 'Order cancelled');
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Order #${widget.orderId}')),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final order = _order;
    if (order == null) {
      if (_loading) return const Center(child: CircularProgressIndicator());
      return ErrorView(
        message: errorText(_error),
        onRetry: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }

    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(statusLabel(order.status), style: theme.textTheme.titleLarge),
          if (_confirming) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            const Text('Confirming your payment...'),
          ],
          if (order.isAwaitingPayment && !_confirming) ...[
            const SizedBox(height: 8),
            const Text('Payment is not confirmed yet. Pull down to refresh.'),
          ],
          const SizedBox(height: 16),
          for (final line in order.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(line.sku),
              subtitle: Text('Qty ${line.quantity} × ${formatMoney(line.unitPrice)}'),
              trailing: Text(formatMoney(line.lineTotal)),
            ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(formatMoney(order.total), style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          if (order.trackingNumber != null) ...[
            const SizedBox(height: 12),
            Text('Tracking number: ${order.trackingNumber}'),
          ],
          if (order.isAwaitingPayment) ...[
            const SizedBox(height: 24),
            OutlinedButton(onPressed: _cancel, child: const Text('Cancel order')),
          ],
        ],
      ),
    );
  }
}
