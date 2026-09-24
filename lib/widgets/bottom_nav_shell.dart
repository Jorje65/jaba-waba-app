import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../services/cart_service.dart';
import '../theme.dart';

class BottomNavShell extends StatelessWidget {
  final Widget child;
  const BottomNavShell({super.key, required this.child});

  int _index(BuildContext context) {
    final loc = GoRouterState.of(context).uri.path;
    if (loc == '/shop') return 1;
    if (loc == '/orders') return 2;
    if (loc == '/profile') return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    return Scaffold(
      body: child,
      floatingActionButton: cart.count > 0
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/cart'),
              backgroundColor: kPrimary,
              icon: const Icon(Icons.shopping_bag_rounded, color: kWhite),
              label: Text('${cart.count} items', style: const TextStyle(color: kWhite, fontWeight: FontWeight.w700)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index(context),
        onDestinationSelected: (i) {
          switch (i) {
            case 0: context.go('/');
            case 1: context.go('/shop');
            case 2: context.go('/orders');
            case 3: context.go('/profile');
          }
        },
        backgroundColor: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1A1A2E) : kWhite,
        indicatorColor: kPrimary.withOpacity(0.1),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.local_drink_rounded), label: 'Shop'),
          NavigationDestination(icon: Icon(Icons.receipt_long_rounded), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Profile'),
        ],
      ),
    );
  }
}
