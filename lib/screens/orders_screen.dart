import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_services.dart';
import '../api/models.dart';
import '../ui/common.dart';
import 'order_detail_screen.dart';

/// Order history, newest first.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late Future<PageResult<Order>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = _load();
  }

  Future<PageResult<Order>> _load() => context.read<Services>().orders.list();

  void _reload() => setState(() => _orders = _load());

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _orders = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: FutureBuilder<PageResult<Order>>(
        future: _orders,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(message: errorText(snapshot.error), onRetry: _reload);
          }
          final orders = snapshot.data!.items;
          if (orders.isEmpty) {
            return const Center(child: Text('You have not placed any orders yet'));
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, i) {
                final order = orders[i];
                return Card(
                  child: ListTile(
                    title: Text('Order #${order.id}'),
                    subtitle: Text(statusLabel(order.status)),
                    trailing: Text(formatMoney(order.total)),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                      );
                      if (mounted) _reload();
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
