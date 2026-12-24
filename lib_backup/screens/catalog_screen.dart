import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/api_services.dart';
import '../api/models.dart';
import '../state/session.dart';
import '../ui/common.dart';
import 'product_screen.dart';

/// Lists published products. Pull down to refresh.
class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key});

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late Future<PageResult<ProductSummary>> _products;

  @override
  void initState() {
    super.initState();
    _products = _load();
  }

  Future<PageResult<ProductSummary>> _load() => context.read<Services>().catalog.browse();

  void _reload() => setState(() => _products = _load());

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _products = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SAZ Fashion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: () => context.read<Session>().logout(),
          ),
        ],
      ),
      body: FutureBuilder<PageResult<ProductSummary>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorView(message: errorText(snapshot.error), onRetry: _reload);
          }
          final products = snapshot.data!.items;
          if (products.isEmpty) {
            return ErrorView(message: 'No products are available yet.', onRetry: _reload);
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: products.length,
              itemBuilder: (context, i) {
                final product = products[i];
                return Card(
                  child: ListTile(
                    title: Text(product.name),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ProductScreen(productId: product.id)),
                    ),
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
