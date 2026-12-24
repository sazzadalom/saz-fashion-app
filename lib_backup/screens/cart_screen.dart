import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/api_services.dart';
import '../api/models.dart';
import '../ui/common.dart';
import 'checkout_screen.dart';

/// The shopping cart. Quantities and totals always come from the server.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  static const _maxQuantity = 10;

  late Future<Cart> _cart;

  @override
  void initState() {
    super.initState();
    _cart = _load();
  }

  Future<Cart> _load() => context.read<Services>().cart.view();

  void _reload() => setState(() => _cart = _load());

  /// Runs one cart change, shows any server message, then reloads the cart.
  Future<void> _change(Future<Cart> Function(Services services) action) async {
    try {
      await action(context.read<Services>());
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My cart')),
      body: FutureBuilder<Cart>(
        future: _cart,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(message: errorText(snapshot.error), onRetry: _reload);
          }

          final cart = snapshot.data!;
          if (cart.items.isEmpty) {
            return const Center(child: Text('Your cart is empty'));
          }
          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, i) => _lineTile(cart.items[i]),
                ),
              ),
              _checkoutBar(cart),
            ],
          );
        },
      ),
    );
  }

  Widget _lineTile(CartLine line) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(line.productName),
      subtitle: Text('${line.sku} · ${formatMoney(line.unitPrice)}'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.remove),
            onPressed: line.quantity > 1
                ? () => _change((s) => s.cart.updateQuantity(line.itemId, line.quantity - 1))
                : null,
          ),
          Text('${line.quantity}'),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: line.quantity < _maxQuantity
                ? () => _change((s) => s.cart.updateQuantity(line.itemId, line.quantity + 1))
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Remove',
            onPressed: () => _change((s) => s.cart.remove(line.itemId)),
          ),
        ],
      ),
    );
  }

  Widget _checkoutBar(Cart cart) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Total ${formatMoney(cart.total)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            FilledButton(
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CheckoutScreen(total: cart.total)),
                );
                if (mounted) _reload();
              },
              child: const Text('Checkout'),
            ),
          ],
        ),
      ),
    );
  }
}
