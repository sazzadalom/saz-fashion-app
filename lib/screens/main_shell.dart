import 'package:flutter/material.dart';

import 'cart_screen.dart';
import 'catalog_screen.dart';
import 'orders_screen.dart';

/// Bottom navigation: Shop, Cart, Orders.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Changing a key rebuilds that tab, so it reloads data each time the tab is opened.
  int _cartVersion = 0;
  int _ordersVersion = 0;

  void _onSelected(int index) {
    setState(() {
      _index = index;
      if (index == 1) _cartVersion++;
      if (index == 2) _ordersVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          const CatalogScreen(),
          CartScreen(key: ValueKey(_cartVersion)),
          OrdersScreen(key: ValueKey(_ordersVersion)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onSelected,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.storefront_outlined), label: 'Shop'),
          NavigationDestination(icon: Icon(Icons.shopping_bag_outlined), label: 'Cart'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
        ],
      ),
    );
  }
}
