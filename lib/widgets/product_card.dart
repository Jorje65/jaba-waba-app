import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../services/cart_service.dart';
import '../theme.dart';

class ProductCard extends StatelessWidget {
  final dynamic product;
  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final name = product['flavour'] ?? product['name'] ?? '';
    final price = (product['price'] ?? 0).toDouble();
    final id = product['id'] ?? '';
    final type = product['type'] ?? '';
    final image = product['image'] ?? '';
    final fmt = NumberFormat('#,##0', 'en');
    final inStock = product['inStock'] ?? true;
    final cart = context.watch<CartService>();
    final inCartQty = cart.items.where((i) => i.id == id).fold<int>(0, (s, i) => s + i.qty);

    return GestureDetector(
      onTap: inStock ? () => context.push('/product/$id') : null,
      child: Opacity(
        opacity: inStock ? 1.0 : 0.5,
        child: Container(
          decoration: BoxDecoration(color: Theme.of(context).cardTheme.color, borderRadius: BorderRadius.circular(20)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: Stack(children: [
                  if (image.toString().startsWith('http'))
                    CachedNetworkImage(imageUrl: image, fit: BoxFit.cover, width: double.infinity,
                        placeholder: (_, __) => Container(color: kLightGrey),
                        errorWidget: (_, __, ___) => Container(color: kLightGrey, child: const Icon(Icons.local_drink_rounded, size: 40, color: kGrey)))
                  else
                    Container(color: kLightGrey, child: Center(child: Icon(Icons.local_drink_rounded, size: 40, color: kPrimary.withOpacity(0.3)))),
                  if (!inStock) Positioned(top: 8, right: 8, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.red.shade400, borderRadius: BorderRadius.circular(6)),
                    child: const Text('Out of stock', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                  )),
                  if (inCartQty > 0) Positioned(top: 8, left: 8, child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(6)),
                    child: Text('$inCartQty in cart', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w700)),
                  )),
                ]),
              ),
            ),
            Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Row(children: [
                  Text('KES ${fmt.format(price)}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w800, fontSize: 13)),
                  const Spacer(),
                  if (inStock) ...[
                    if (inCartQty > 0) ...[
                      // Show - qty + controls
                      GestureDetector(
                        onTap: () {
                          final idx = cart.items.indexWhere((i) => i.id == id);
                          if (idx >= 0) cart.decrement(idx);
                        },
                        child: Container(width: 26, height: 26, decoration: BoxDecoration(color: kError.withOpacity(0.1), borderRadius: BorderRadius.circular(7)),
                          child: const Icon(Icons.remove, color: kError, size: 14)),
                      ),
                      Padding(padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text('$inCartQty', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                      GestureDetector(
                        onTap: () => cart.add(id: id, name: name, size: product['size'] ?? '500ml', type: type, price: price, image: image),
                        child: Container(width: 26, height: 26, decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(7)),
                          child: const Icon(Icons.add, color: kWhite, size: 14)),
                      ),
                    ] else ...[
                      // Show add button
                      GestureDetector(
                        onTap: () => cart.add(id: id, name: name, size: product['size'] ?? '500ml', type: type, price: price, image: image),
                        child: Container(width: 28, height: 28, decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(8)),
                          child: const Icon(Icons.add, color: kWhite, size: 16)),
                      ),
                    ],
                  ],
                ]),
              ],
            )),
          ]),
        ),
      ),
    );
  }
}
