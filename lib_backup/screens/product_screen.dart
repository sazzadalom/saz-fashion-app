import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../api/api_services.dart';
import '../api/models.dart';
import '../ui/common.dart';

/// Product page. The shopper picks a size and colour, a quantity, and adds it to the cart.
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.productId});

  final int productId;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  // Must match the backend limit per cart line.
  static const _maxQuantity = 10;

  late Future<ProductDetail> _product;
  Variant? _selected;
  int _quantity = 1;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _product = _load();
  }

  Future<ProductDetail> _load() => context.read<Services>().catalog.product(widget.productId);

  Future<void> _addToCart() async {
    final variant = _selected;
    if (variant == null) {
      showMessage(context, 'Choose a size and colour first');
      return;
    }

    setState(() => _adding = true);
    try {
      await context.read<Services>().cart.add(variantId: variant.id, quantity: _quantity);
      if (mounted) showMessage(context, 'Added to cart');
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _adding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: FutureBuilder<ProductDetail>(
        future: _product,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: errorText(snapshot.error),
              onRetry: () => setState(() => _product = _load()),
            );
          }

          final product = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(product.name, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(product.categoryName, style: theme.textTheme.bodyMedium),
              if (product.description != null) ...[
                const SizedBox(height: 12),
                Text(product.description!),
              ],
              const SizedBox(height: 20),
              Text('Size and colour', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final variant in product.variants)
                    ChoiceChip(
                      label: Text('${variant.size} / ${variant.colour}'),
                      selected: _selected?.id == variant.id,
                      onSelected: (_) => setState(() => _selected = variant),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (_selected != null)
                Text(formatMoney(_selected!.price), style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                  ),
                  Text('$_quantity', style: theme.textTheme.titleMedium),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _quantity < _maxQuantity
                        ? () => setState(() => _quantity++)
                        : null,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _adding ? null : _addToCart,
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Add to cart'),
              ),
            ],
          );
        },
      ),
    );
  }
}
