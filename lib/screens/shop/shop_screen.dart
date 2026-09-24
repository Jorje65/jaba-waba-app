import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key});
  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  List<dynamic> _products = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final p = await context.read<ApiService>().getProducts();
      if (mounted) setState(() { _products = p; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  /// Group products by flavour — one entry per unique flavour
  List<Map<String, dynamic>> get _flavours {
    final Map<String, Map<String, dynamic>> grouped = {};
    for (final p in _products) {
      final flavour = (p['flavour'] ?? p['name'] ?? '').toString();
      if (flavour.isEmpty) continue;
      // Skip internal products like "concentrate"
      if (flavour.toLowerCase() == 'concentrate') continue;

      if (!grouped.containsKey(flavour)) {
        grouped[flavour] = {
          'flavour': flavour,
          'image': p['image'] ?? '',
          'description': p['description'] ?? '',
          'tasteProfile': p['tasteProfile'] ?? '',
          'ingredients': p['ingredients'] ?? [],
          'benefits': p['benefits'] ?? [],
          'goals': p['goals'] ?? [],
          'hasColdPressed': false,
          'hasFizzy': false,
          'coldPressedId': null,
          'fizzyId': null,
          'price500': 0,
          'price1L': 0,
          'fizzyPrice500': 0,
          'fizzyPrice1L': 0,
          'inStock': false,
        };
      }

      final entry = grouped[flavour]!;
      final type = (p['type'] ?? '').toString();
      final size = (p['size'] ?? '500ml').toString();
      final price = (p['price'] as num?)?.toDouble() ?? 0;
      final inStock = p['inStock'] ?? p['available'] ?? true;

      // Use any available image
      if (entry['image'] == '' && (p['image'] ?? '').toString().isNotEmpty) {
        entry['image'] = p['image'];
      }

      if (inStock == true) entry['inStock'] = true;

      if (type == 'fizzy') {
        entry['hasFizzy'] = true;
        entry['fizzyId'] = p['id'];
        if (size.contains('1')) { entry['fizzyPrice1L'] = price; }
        else { entry['fizzyPrice500'] = price; }
      } else {
        entry['hasColdPressed'] = true;
        entry['coldPressedId'] = p['id'];
        if (size.contains('1')) { entry['price1L'] = price; }
        else { entry['price500'] = price; }
      }
    }
    return grouped.values.where((f) => f['inStock'] == true || f['hasColdPressed'] == true || f['hasFizzy'] == true).toList();
  }

  @override
  Widget build(BuildContext context) {
    final flavours = _flavours;
    final cart = context.watch<CartService>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shop', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (cart.count > 0) GestureDetector(
            onTap: () => context.push('/cart'),
            child: Container(
              margin: const EdgeInsets.only(right: 16),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(20)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.shopping_bag_rounded, color: kWhite, size: 16),
                const SizedBox(width: 6),
                Text('${cart.count}', style: const TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 13)),
              ]),
            ),
          ),
          IconButton(icon: const Icon(Icons.search_rounded), onPressed: () {}),
        ],
      ),
      body: _loading
          ? const JabaLoader()
          : Stack(children: [
              RefreshIndicator(
                color: kPrimary,
                onRefresh: _load,
                child: GridView.builder(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, cart.count > 0 ? 100 : 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, childAspectRatio: 0.72, mainAxisSpacing: 14, crossAxisSpacing: 14),
                  itemCount: flavours.length,
                  itemBuilder: (_, i) => _FlavourCard(flavour: flavours[i]),
                ),
              ),
              // Sticky cart bar
              if (cart.count > 0) Positioned(
                bottom: 16, left: 16, right: 16,
                child: GestureDetector(
                  onTap: () => context.push('/cart'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    decoration: BoxDecoration(
                      color: kPrimary,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4))],
                    ),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                        child: Text('${cart.count}', style: const TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                      const SizedBox(width: 12),
                      const Text('View Cart', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 15)),
                      const Spacer(),
                      Text('KES ${cart.subtotal.toInt().toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},')}', style: const TextStyle(color: kWhite, fontWeight: FontWeight.w900, fontSize: 16)),
                    ]),
                  ),
                ),
              ),
            ]),
    );
  }
}

class _FlavourCard extends StatelessWidget {
  final Map<String, dynamic> flavour;
  const _FlavourCard({required this.flavour});

  @override
  Widget build(BuildContext context) {
    final name = flavour['flavour'] ?? '';
    final image = (flavour['image'] ?? '').toString();
    final hasFizzy = flavour['hasFizzy'] == true;
    final hasCold = flavour['hasColdPressed'] == true;
    final basePrice = (flavour['price500'] as num?) ?? (flavour['fizzyPrice500'] as num?) ?? 0;

    return GestureDetector(
      onTap: () => context.push('/product/${flavour['coldPressedId'] ?? flavour['fizzyId']}', extra: flavour),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark ? kDarkSoft : kWhite,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Image
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: Stack(children: [
                if (image.startsWith('http'))
                  CachedNetworkImage(
                    imageUrl: image, fit: BoxFit.cover, width: double.infinity,
                    placeholder: (_, __) => Container(color: kLightGrey),
                    errorWidget: (_, __, ___) => _placeholder(),
                  )
                else
                  _placeholder(),
                // Type badges
                Positioned(bottom: 8, left: 8, child: Row(children: [
                  if (hasCold) _badge('🍃', kPrimary),
                  if (hasCold && hasFizzy) const SizedBox(width: 4),
                  if (hasFizzy) _badge('✨', kAccent),
                ])),
              ]),
            ),
          ),
          // Info
          Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Row(children: [
                Text('From KES ${basePrice.toInt()}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w800, fontSize: 13)),
                const Spacer(),
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.arrow_forward_rounded, color: kWhite, size: 16),
                ),
              ]),
            ],
          )),
        ]),
      ),
    );
  }

  Widget _placeholder() => Container(color: kLightGrey, child: Center(child: Icon(Icons.local_drink_rounded, size: 40, color: kPrimary.withOpacity(0.3))));

  Widget _badge(String emoji, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(0.9), borderRadius: BorderRadius.circular(6)),
    child: Text(emoji, style: const TextStyle(fontSize: 12)),
  );
}
