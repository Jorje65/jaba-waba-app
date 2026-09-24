import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});
  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Map<String, dynamic>? _flavourData;
  List<dynamic> _allProducts = [];
  bool _loading = true;
  int _qty = 1;
  String _size = '500ml';
  String _type = 'cold-pressed'; // cold-pressed or fizzy

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      _allProducts = await context.read<ApiService>().getProducts();
      // Find the tapped product
      final product = _allProducts.firstWhere((p) => p['id'] == widget.productId, orElse: () => null);
      if (product == null) { if (mounted) setState(() => _loading = false); return; }

      final flavour = product['flavour'] ?? product['name'] ?? '';
      final type = product['type'] ?? 'cold-pressed';

      // Gather all variants of this flavour
      final variants = _allProducts.where((p) => (p['flavour'] ?? p['name']) == flavour).toList();

      final hasCold = variants.any((p) => p['type'] != 'fizzy');
      final hasFizzy = variants.any((p) => p['type'] == 'fizzy');

      _flavourData = {
        'flavour': flavour,
        'image': product['image'] ?? '',
        'description': product['description'] ?? '',
        'tasteProfile': product['tasteProfile'] ?? '',
        'ingredients': product['ingredients'] ?? [],
        'benefits': product['benefits'] ?? [],
        'goals': product['goals'] ?? [],
        'hasColdPressed': hasCold,
        'hasFizzy': hasFizzy,
        'variants': variants,
      };
      _type = type;

      if (mounted) setState(() => _loading = false);
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  /// Get the correct product variant for current selections
  Map<String, dynamic>? get _selectedVariant {
    if (_flavourData == null) return null;
    final variants = _flavourData!['variants'] as List;
    // Find matching type + size
    final match = variants.firstWhere(
      (p) => (p['type'] ?? 'cold-pressed') == _type && (p['size'] ?? '').toString().contains(_size == '1L' ? '1' : '500'),
      orElse: () => variants.firstWhere(
        (p) => (p['type'] ?? 'cold-pressed') == _type,
        orElse: () => variants.isNotEmpty ? variants.first : null,
      ),
    );
    return match;
  }

  double get _price {
    final variant = _selectedVariant;
    if (variant != null) return (variant['price'] as num?)?.toDouble() ?? 0;
    // Fallback pricing
    if (_type == 'fizzy') return _size == '1L' ? 1400 : 700;
    return _size == '1L' ? 1200 : 600;
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: const JabaLoader());
    if (_flavourData == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Product not found')));

    final name = _flavourData!['flavour'] ?? '';
    final image = (_flavourData!['image'] ?? '').toString();
    final description = (_flavourData!['description'] ?? '').toString();
    final tasteProfile = (_flavourData!['tasteProfile'] ?? '').toString();
    final ingredients = List<String>.from(_flavourData!['ingredients'] ?? []);
    final benefits = List<String>.from(_flavourData!['benefits'] ?? []);
    final goals = List<String>.from(_flavourData!['goals'] ?? []);
    final hasCold = _flavourData!['hasColdPressed'] == true;
    final hasFizzy = _flavourData!['hasFizzy'] == true;
    final fmt = NumberFormat('#,##0', 'en');

    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          expandedHeight: 300, pinned: true,
          leading: IconButton(
            icon: Container(padding: EdgeInsets.all(8), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite.withOpacity(0.9), shape: BoxShape.circle),
              child: Icon(Icons.arrow_back_rounded, size: 20, color: Theme.of(context).brightness == Brightness.dark ? kWhite : kDark)),
            onPressed: () => context.pop()),
          flexibleSpace: FlexibleSpaceBar(
            background: image.startsWith('http')
                ? CachedNetworkImage(imageUrl: image, fit: BoxFit.cover)
                : Container(color: kLightGrey, child: Center(child: Icon(Icons.local_drink_rounded, size: 64, color: kPrimary.withOpacity(0.2))))),
        ),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(24), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Flavour name + price
            Text(name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            if (tasteProfile.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(tasteProfile, style: const TextStyle(color: kGrey, fontSize: 14, fontStyle: FontStyle.italic)),
            ],
            const SizedBox(height: 12),
            Text('KES ${fmt.format(_price)}', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: kPrimary)),

            //  TYPE SELECTOR (Fizzy / Cold Pressed) 
            if (hasCold && hasFizzy) ...[
              const SizedBox(height: 24),
              const Text('Style', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 10),
              Row(children: [
                _typeOption('x Cold Pressed', 'cold-pressed', kPrimary),
                const SizedBox(width: 10),
                _typeOption('S Fizzy', 'fizzy', kAccent),
              ]),
            ] else ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: (hasFizzy ? kAccent : kPrimary).withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(hasFizzy ? 'S Fizzy' : 'x Cold Pressed', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: hasFizzy ? kAccent : kPrimary)),
              ),
            ],

            //  SIZE SELECTOR 
            const SizedBox(height: 20),
            const Text('Size', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 10),
            Row(children: [
              _sizeOption('500ml', '500ml'),
              const SizedBox(width: 10),
              _sizeOption('1 Litre', '1L'),
            ]),

            //  QUANTITY 
            const SizedBox(height: 20),
            Row(children: [
              const Text('Quantity', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const Spacer(),
              Container(
                decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  IconButton(icon: const Icon(Icons.remove, size: 18), onPressed: () { if (_qty > 1) setState(() => _qty--); }),
                  Text('$_qty', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  IconButton(icon: const Icon(Icons.add, size: 18), onPressed: () => setState(() => _qty++)),
                ]),
              ),
            ]),

            //  DESCRIPTION 
            if (description.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(description, style: TextStyle(fontSize: 14, height: 1.6, color: Theme.of(context).brightness == Brightness.dark ? Colors.white70 : kDarkSoft)),
            ],

            //  GOALS 
            if (goals.isNotEmpty) ...[
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: goals.map((g) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: kGold.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                child: Text(g, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kGold)),
              )).toList()),
            ],

            //  INGREDIENTS 
            if (ingredients.isNotEmpty) ...[
              const SizedBox(height: 20),
              const Text('Ingredients', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              Text(ingredients.join(' ⬢ '), style: const TextStyle(color: kGrey, fontSize: 13)),
            ],

            //  BENEFITS 
            if (benefits.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text('Benefits', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              ...benefits.map((b) => Padding(padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [const Icon(Icons.check_circle, color: kSuccess, size: 16), const SizedBox(width: 8), Expanded(child: Text(b, style: const TextStyle(fontSize: 13)))]))),
            ],
            const SizedBox(height: 100),
          ],
        ))),
      ]),
      // Fixed bottom bar
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -4))],
        ),
        child: SafeArea(
          child: SizedBox(height: 54, child: ElevatedButton(
            onPressed: _addToCart,
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary, foregroundColor: kWhite,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), elevation: 0,
            ),
            child: Text('Add to Cart ⬢ KES ${fmt.format(_price * _qty)}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          )),
        ),
      ),
    );
  }

  void _addToCart() {
    final variant = _selectedVariant;
    final id = variant?['id'] ?? widget.productId;
    final name = _flavourData!['flavour'] ?? '';
    final image = (_flavourData!['image'] ?? '').toString();

    for (var i = 0; i < _qty; i++) {
      context.read<CartService>().add(id: id, name: name, size: _size, type: _type, price: _price, image: image);
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$_qty  $name ($_size, ${_type == 'fizzy' ? 'Fizzy' : 'Cold Pressed'}) added'),
      backgroundColor: kPrimary, behavior: SnackBarBehavior.floating,
    ));
  }

  Widget _typeOption(String label, String value, Color color) {
    final selected = _type == value;
    return Expanded(child: GestureDetector(
      onTap: () => setState(() => _type = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.1) : kLightGrey,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? color : Colors.transparent, width: 2),
        ),
        child: Center(child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? color : kGrey))),
      ),
    ));
  }

  Widget _sizeOption(String label, String value) {
    final selected = _size == value;
    return Expanded(child: GestureDetector(
      onTap: () => setState(() => _size = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? kPrimary.withOpacity(0.1) : kLightGrey,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? kPrimary : Colors.transparent, width: 2),
        ),
        child: Center(child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: selected ? kPrimary : kGrey))),
      ),
    ));
  }
}





