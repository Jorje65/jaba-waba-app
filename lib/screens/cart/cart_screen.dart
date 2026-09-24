import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/cart_service.dart';
import '../../services/api.dart';
import '../../theme.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});
  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _discountCtrl = TextEditingController();
  String? _discountError;
  bool _validating = false;

  Future<void> _applyDiscount() async {
    final code = _discountCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() { _validating = true; _discountError = null; });
    try {
      final r = await context.read<ApiService>().validateDiscount(code, context.read<CartService>().subtotal);
      if (r['valid'] == true) {
        final type = r['type'] as String;
        final value = (r['value'] as num).toDouble();
        final cart = context.read<CartService>();
        final amount = type == 'percentage' ? cart.subtotal * value / 100 : value;
        cart.applyDiscount(code, amount);
      } else {
        setState(() => _discountError = r['error'] ?? 'Invalid code');
      }
    } catch (_) {
      setState(() => _discountError = 'Could not validate');
    }
    setState(() => _validating = false);
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    final fmt = NumberFormat('#,##0', 'en');

    return Scaffold(
      appBar: AppBar(title: const Text('Cart'), leading: BackButton(onPressed: () => context.pop())),
      body: cart.items.isEmpty
          ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.shopping_bag_outlined, size: 64, color: kGrey.withOpacity(0.4)),
              const SizedBox(height: 16),
              const Text('Your cart is empty', style: TextStyle(color: kGrey, fontSize: 16)),
              const SizedBox(height: 16),
              ElevatedButton(onPressed: () => context.go('/shop'), child: const Text('Start Shopping')),
            ]))
          : Column(children: [
              Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
                ...List.generate(cart.items.length, (i) {
                  final item = cart.items[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite, borderRadius: BorderRadius.circular(16)),
                    child: Row(children: [
                      Container(width: 52, height: 52, decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(12)),
                        child: const Icon(Icons.local_drink_rounded, color: kPrimary, size: 24)),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                        Text('${item.size} • ${item.type}', style: const TextStyle(color: kGrey, fontSize: 12)),
                      ])),
                      Column(children: [
                        Text('KES ${fmt.format(item.price * item.qty)}', style: const TextStyle(fontWeight: FontWeight.w700, color: kPrimary)),
                        const SizedBox(height: 6),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          _qtyBtn(Icons.remove, () => cart.decrement(i)),
                          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('${item.qty}', style: const TextStyle(fontWeight: FontWeight.w700))),
                          _qtyBtn(Icons.add, () => cart.increment(i)),
                        ]),
                      ]),
                    ]),
                  );
                }),
                // Discount code input
                const SizedBox(height: 12),
                if (cart.discountCode == null) Row(children: [
                  Expanded(child: TextField(controller: _discountCtrl,
                    decoration: InputDecoration(hintText: 'Discount code', errorText: _discountError, isDense: true))),
                  const SizedBox(width: 8),
                  ElevatedButton(onPressed: _validating ? null : _applyDiscount,
                    style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14)),
                    child: _validating ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: kWhite)) : const Text('Apply')),
                ]) else Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: kSuccess.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(children: [
                    const Icon(Icons.check_circle, color: kSuccess, size: 18),
                    const SizedBox(width: 8),
                    Text('Code "${cart.discountCode}" applied', style: const TextStyle(color: kSuccess, fontWeight: FontWeight.w600, fontSize: 13)),
                  ])),
              ])),
              _buildSummary(context, cart, fmt),
            ]),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(width: 28, height: 28, decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 14)),
  );

  Widget _buildSummary(BuildContext context, CartService cart, NumberFormat fmt) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite, borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))]),
      child: SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Subtotal', style: TextStyle(color: kGrey)),
          Text('KES ${fmt.format(cart.subtotal)}', style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
        if (cart.discountAmount > 0) ...[
          const SizedBox(height: 6),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Discount', style: TextStyle(color: kSuccess)),
            Text('-KES ${fmt.format(cart.discountAmount)}', style: const TextStyle(fontWeight: FontWeight.w700, color: kSuccess)),
          ]),
        ],
        const SizedBox(height: 12),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          Text('KES ${fmt.format(cart.total)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kPrimary)),
        ]),
        const SizedBox(height: 16),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () => context.push('/checkout'),
          child: const Text('Proceed to Checkout'),
        )),
      ])),
    );
  }
}
