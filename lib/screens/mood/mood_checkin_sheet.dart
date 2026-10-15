import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api.dart';
import '../../theme.dart';

class MoodCheckInSheet extends StatelessWidget {
  const MoodCheckInSheet({super.key});

  static Future<void> showIfNeeded(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final lastCheck = prefs.getString('mood_check_date') ?? '';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (lastCheck == today) return;
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
      builder: (_) => const MoodCheckInSheet(),
    );
  }

  static const _moods = [
    {'icon': 'bedtime', 'label': 'Tired', 'rec': 'Passion Fusion', 'tip': 'Vitamin C boosts energy naturally'},
    {'icon': 'whatshot', 'label': 'Drained', 'rec': 'Berry Mix', 'tip': 'Antioxidants help recovery'},
    {'icon': 'psychology', 'label': 'Focused', 'rec': 'Minty Pine', 'tip': 'Mint sharpens concentration'},
    {'icon': 'sick', 'label': 'Hungover', 'rec': 'Lemon Ginger', 'tip': 'Ginger settles your stomach'},
    {'icon': 'fitness_center', 'label': 'Gym Mode', 'rec': 'Tropical Mashup', 'tip': 'Coconut water rehydrates fast'},
    {'icon': 'celebration', 'label': 'Social', 'rec': 'Strawberry Hibiscus', 'tip': 'Share the vibe with friends'},
    {'icon': 'palette', 'label': 'Creative', 'rec': 'Strawberry Hibiscus', 'tip': 'Berries fuel brain flow'},
    {'icon': 'stress_management', 'label': 'Stressed', 'rec': 'Lemon Mint', 'tip': 'Citrus + mint calms the mind'},
  ];

  static const _iconMap = <String, IconData>{
    'bedtime': Icons.bedtime,
    'whatshot': Icons.whatshot,
    'psychology': Icons.psychology,
    'sick': Icons.sick,
    'fitness_center': Icons.fitness_center,
    'celebration': Icons.celebration,
    'palette': Icons.palette,
    'stress_management': Icons.sentiment_dissatisfied,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 40, height: 4, decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('How are you feeling today?', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        const Text("We'll recommend the perfect juice for your mood", style: TextStyle(color: kGrey, fontSize: 13)),
        const SizedBox(height: 24),
        GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.85),
          itemCount: _moods.length,
          itemBuilder: (_, i) => _MoodTile(mood: _moods[i], onTap: () => _select(context, _moods[i])),
        ),
      ]),
    );
  }

  void _select(BuildContext context, Map<String, String> mood) async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mood_check_date', DateTime.now().toIso8601String().substring(0, 10));
    await prefs.setString('today_mood', mood['label']!);
    // Emit behavioral signal to the backend (fire-and-forget). Previously this
    // mood data only lived on-device; now it reaches the signal spine so the
    // business can learn from aggregate mood → order patterns.
    try {
      final customerId = prefs.getString('customer_id');
      // ignore: use_build_context_synchronously
      context.read<ApiService>().postSignal(
        'mood.logged',
        {'mood': mood['label'], 'recommended': mood['rec']},
        customerId: customerId,
      );
    } catch (_) {}
    if (!context.mounted) return;
    Navigator.pop(context);
    // Show recommendation
    showModalBottomSheet(context: context, backgroundColor: Colors.transparent,
      builder: (_) => _RecommendationSheet(mood: mood));
  }
}

class _MoodTile extends StatelessWidget {
  final Map<String, String> mood;
  final VoidCallback onTap;
  const _MoodTile({required this.mood, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(onTap: onTap, child: Container(
      decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A3A) : kCream, borderRadius: BorderRadius.circular(16), border: Border.all(color: isDark ? Colors.white12 : kLightGrey)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(MoodCheckInSheet._iconMap[mood['icon']] ?? Icons.mood, size: 28, color: kPrimary),
        const SizedBox(height: 4),
        Text(mood['label']!, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? Colors.white : kDark)),
      ]),
    ));
  }
}

class _RecommendationSheet extends StatefulWidget {
  final Map<String, String> mood;
  const _RecommendationSheet({required this.mood});
  @override
  State<_RecommendationSheet> createState() => _RecommendationSheetState();
}

class _RecommendationSheetState extends State<_RecommendationSheet> {
  String? _productId;

  @override
  void initState() { super.initState(); _findProduct(); }

  Future<void> _findProduct() async {
    try {
      final api = context.read<ApiService>();
      final products = await api.getProducts();
      final rec = widget.mood['rec']!.toLowerCase();
      // Match by flavour field first (most accurate), then by name
      final match = products.firstWhere(
        (p) => (p['flavour'] ?? '').toString().toLowerCase().contains(rec) ||
               (p['name'] ?? '').toString().toLowerCase().contains(rec),
        orElse: () => null,
      );
      if (match != null && mounted) setState(() => _productId = match['id']);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(MoodCheckInSheet._iconMap[widget.mood['icon']] ?? Icons.mood, size: 48, color: kPrimary),
        const SizedBox(height: 12),
        Text('Feeling ${widget.mood['label']}?', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text(widget.mood['tip']!, style: const TextStyle(color: kGrey, fontSize: 13)),
        const SizedBox(height: 20),
        Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(
          gradient: LinearGradient(colors: [kPrimary.withOpacity(0.08), kPrimary.withOpacity(0.03)]),
          borderRadius: BorderRadius.circular(16), border: Border.all(color: kPrimary.withOpacity(0.15))),
          child: Row(children: [
            const Icon(Icons.local_drink_rounded, color: kPrimary, size: 28),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('We recommend', style: TextStyle(color: kGrey, fontSize: 11)),
              Text(widget.mood['rec']!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: kPrimary)),
            ])),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            if (_productId != null) {
              context.push('/product/$_productId');
            } else {
              context.push('/shop');
            }
          },
          child: Text('View ${widget.mood['rec']}'),
        )),
        const SizedBox(height: 8),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Maybe later', style: TextStyle(color: kGrey))),
      ]),
    );
  }
}

