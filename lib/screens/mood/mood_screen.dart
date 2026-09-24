import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../theme.dart';

class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key});
  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  String? _selected;
  List<dynamic> _products = [];

  static final _moods = {
    'Focus': {'icon': Icons.psychology, 'color': kFocus, 'match': ['Mint Pine', 'Lemon Mint']},
    'Recovery': {'icon': Icons.fitness_center, 'color': kRecovery, 'match': ['Berry Mix', 'Lemon Ginger']},
    'Social Energy': {'icon': Icons.celebration, 'color': kSocial, 'match': ['Tropical Mashup', 'Passion Fusion']},
    'Gym Fuel': {'icon': Icons.sports_gymnastics, 'color': kGym, 'match': ['Passion Fusion', 'Tropical Mashup']},
    'Hangover Recovery': {'icon': Icons.local_cafe, 'color': kHangover, 'match': ['Lemon Mint', 'Lemon Ginger']},
    'Creative Flow': {'icon': Icons.palette, 'color': kCreative, 'match': ['Strawberry Hibiscus', 'Berry Mix']},
  };

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      _products = await context.read<ApiService>().getProducts();
      if (mounted) setState(() {});
    } catch (_) {}
  }

  List<dynamic> get _recommendations {
    if (_selected == null) return [];
    final matches = (_moods[_selected]!['match'] as List<String>);
    return _products.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      return matches.any((m) => name.contains(m.toLowerCase()));
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Energy'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('What\'s your mood?', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('We\'ll match the perfect blend.', style: TextStyle(color: kGrey)),
        const SizedBox(height: 24),
        ..._moods.entries.map((e) => _moodCard(e.key, e.value)),
        if (_selected != null && _recommendations.isNotEmpty) ...[
          const SizedBox(height: 32),
          const Text('Recommended for you', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ..._recommendations.map((p) => _recCard(p)),
        ],
      ]),
    );
  }

  Widget _moodCard(String name, Map<String, dynamic> data) {
    final active = _selected == name;
    final color = data['color'] as Color;
    return GestureDetector(
      onTap: () => setState(() => _selected = name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: active ? color.withOpacity(0.1) : kWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? color : Colors.transparent, width: 2),
        ),
        child: Row(children: [
          Icon(data['icon'] as IconData, size: 28, color: color),
          const SizedBox(width: 14),
          Text(name, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: active ? color : kDark)),
          const Spacer(),
          if (active) Icon(Icons.check_circle, color: color, size: 22),
        ]),
      ),
    );
  }

  Widget _recCard(dynamic p) {
    final name = p['name'] ?? '';
    final price = (p['price'] ?? 0).toDouble();
    return Container(
      margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(12)),
          child: const Icon(Icons.local_drink_rounded, color: kPrimary, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          Text('KES ${price.toInt()}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600, fontSize: 13)),
        ])),
        ElevatedButton(
          onPressed: () {
            context.read<CartService>().add(id: p['id'], name: name, size: '500ml', type: p['type'] ?? '', price: price);
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$name added!'), backgroundColor: kPrimary, behavior: SnackBarBehavior.floating));
          },
          style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          child: const Text('Add', style: TextStyle(fontSize: 13)),
        ),
      ]),
    );
  }
}
