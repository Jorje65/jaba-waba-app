import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../services/update_checker.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';
import '../mood/mood_checkin_sheet.dart';
import 'promo_banner.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> _products = [];
  bool _loading = true;
  final _fmt = NumberFormat('#,##0', 'en');

  @override
  void initState() { super.initState(); _load(); _showMoodCheck(); _checkUpdate(); }

  Future<void> _checkUpdate() async {
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) UpdateChecker.check(context);
  }

  Future<void> _showMoodCheck() async {
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) MoodCheckInSheet.showIfNeeded(context);
  }

  Future<void> _load() async {
    try {
      final p = await context.read<ApiService>().getProducts();
      if (mounted) setState(() { _products = p; _loading = false; });
    } catch (_) { if (mounted) setState(() => _loading = false); }
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(backgroundColor: kDark, body: const JabaLoader());
    return Scaffold(
      body: RefreshIndicator(color: kPrimary, onRefresh: _load,
        child: CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
          _appBar(), SliverToBoxAdapter(child: _hero()),
          SliverToBoxAdapter(child: _moodSection()),
          SliverToBoxAdapter(child: _wellnessTipCard()),
          SliverToBoxAdapter(child: _hydrationCard()),
          SliverToBoxAdapter(child: _sectionTitle('Best Sellers')),
          SliverToBoxAdapter(child: _horizontalProducts(_groupByFlavour(_products).take(6).toList())),
          SliverToBoxAdapter(child: _sectionTitle('Cold Pressed')),
          SliverToBoxAdapter(child: _horizontalProducts(_groupByFlavour(_products.where((p) => p['type'] == 'cold-pressed').toList()))),
          SliverToBoxAdapter(child: _sectionTitle('Fizzy Collection')),
          SliverToBoxAdapter(child: _horizontalProducts(_groupByFlavour(_products.where((p) => p['type'] == 'fizzy').toList()))),
          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ]),
      ),
    );
  }

  Widget _appBar() => SliverAppBar(floating: true, backgroundColor: Theme.of(context).scaffoldBackgroundColor.withOpacity(0.95),
    title: Row(children: [
      Container(width: 38, height: 38, decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight]), borderRadius: BorderRadius.circular(12)),
        child: const Center(child: Text('JW', style: TextStyle(color: kWhite, fontSize: 14, fontWeight: FontWeight.w900)))),
      const SizedBox(width: 12),
      const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Jaba Waba', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        Text('Premium Wellness Fuel', style: TextStyle(fontSize: 10, color: kGrey, fontWeight: FontWeight.w500)),
      ]),
    ]),
    actions: [
      IconButton(icon: const Icon(Icons.spa_rounded, size: 22), onPressed: () => context.push('/wellness')),
      IconButton(
        icon: Icon(context.watch<ThemeNotifier>().isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, size: 22),
        onPressed: () => context.read<ThemeNotifier>().toggle(),
      ),
      IconButton(icon: const Icon(Icons.notifications_none_rounded), onPressed: () => context.push('/notifications')),
    ],
  );

  Widget _hero() => const PromoBanner();

  Widget _moodSection() => Padding(padding: const EdgeInsets.only(top: 28), child: Column(
    crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(padding: EdgeInsets.symmetric(horizontal: 16),
        child: Text('Choose Your Energy', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
      const SizedBox(height: 14),
      SizedBox(height: 100, child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal,
        children: [
          _moodChip(Icons.psychology, 'Focus', const Color(0xFF4A9B6F)),
          _moodChip(Icons.spa, 'Recovery', const Color(0xFF6B2D5B)),
          _moodChip(Icons.celebration, 'Social', const Color(0xFFF4A940)),
          _moodChip(Icons.fitness_center, 'Gym Fuel', const Color(0xFFE8A838)),
          _moodChip(Icons.water_drop, 'Hangover', const Color(0xFFA8C44D)),
          _moodChip(Icons.palette, 'Creative', const Color(0xFFC44D7B)),
        ],
      )),
    ],
  )).animate().fadeIn(delay: 200.ms, duration: 500.ms);

  Widget _moodChip(IconData icon, String label, Color color) => GestureDetector(
    onTap: () => context.push('/mood'),
    child: Container(width: 85, margin: const EdgeInsets.only(right: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color.withOpacity(0.15), color.withOpacity(0.05)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(18), border: Border.all(color: color.withOpacity(0.2))),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 28, color: color),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
      ])),
  );

  Widget _wellnessTipCard() => GestureDetector(
    onTap: () => context.push('/wellness'),
    child: Container(
      margin: const EdgeInsets.fromLTRB(16, 24, 16, 0), padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [kPrimary.withOpacity(0.08), kPrimary.withOpacity(0.02)]),
        borderRadius: BorderRadius.circular(18), border: Border.all(color: kPrimary.withOpacity(0.15))),
      child: Row(children: [
        Container(width: 48, height: 48, decoration: BoxDecoration(
          gradient: LinearGradient(colors: [kPrimary.withOpacity(0.2), kPrimary.withOpacity(0.1)]), borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.spa_rounded, color: kPrimary, size: 22)),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Wellness Tip', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          SizedBox(height: 3),
          Text('Need clean focus today? Try Minty Pine - cool mint sharpens your mind naturally.', style: TextStyle(color: kGrey, fontSize: 12, height: 1.3)),
        ])),
        const Icon(Icons.arrow_forward_ios_rounded, color: kPrimary, size: 14),
      ]),
    ),
  ).animate().fadeIn(delay: 400.ms, duration: 500.ms);

  Widget _hydrationCard() => GestureDetector(
    onTap: () => context.push('/hydration'),
    child: Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0), padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0077B6), Color(0xFF00B4D8)]),
        borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        const Icon(Icons.water_drop_rounded, size: 32, color: kWhite),
        const SizedBox(width: 14),
        const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Hydration Streak', style: TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 14)),
          SizedBox(height: 3),
          Text('Track your daily intake, earn badges & rewards', style: TextStyle(color: Colors.white70, fontSize: 12)),
        ])),
        Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
          child: const Text('Track', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 12))),
      ]),
    ),
  ).animate().fadeIn(delay: 500.ms, duration: 500.ms);

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 14),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      GestureDetector(onTap: () => context.push('/shop'),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: kPrimary.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
          child: const Text('See All', style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 12)))),
    ]),
  );

  List<dynamic> _groupByFlavour(List<dynamic> products) {
    final Map<String, dynamic> byFlavour = {};
    for (final p in products) {
      final flavour = p['flavour'] ?? p['name'] ?? '';
      if (!byFlavour.containsKey(flavour)) {
        byFlavour[flavour] = p;
      } else {
        final existing = byFlavour[flavour];
        if ((existing['image'] == null || existing['image'] == '') && p['image'] != null) byFlavour[flavour] = p;
        if (p['size'] == '500ml' && existing['size'] != '500ml') byFlavour[flavour] = p;
      }
    }
    return byFlavour.values.toList();
  }

  Widget _horizontalProducts(List<dynamic> items) => SizedBox(height: 260,
    child: ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16), scrollDirection: Axis.horizontal,
      itemCount: items.length,
      itemBuilder: (_, i) => Container(width: 175, margin: const EdgeInsets.only(right: 14), child: _premiumCard(items[i]))
          .animate().fadeIn(delay: (100 * i).ms, duration: 400.ms).slideX(begin: 0.1, end: 0),
    ),
  );

  Widget _premiumCard(dynamic p) {
    final name = p['name'] ?? '';
    final price = (p['price'] ?? 0).toDouble();
    final image = p['image'] ?? '';
    final id = p['id'] ?? '';
    final type = p['type'] ?? '';
    final size = p['size'] ?? '500ml';

    return GestureDetector(
      onTap: () => context.push('/product/$id'),
      child: Container(
        decoration: BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite, borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16, offset: const Offset(0, 6))]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            child: Stack(fit: StackFit.expand, children: [
              CachedNetworkImage(imageUrl: image, fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: kLightGrey, child: const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary)))),
                errorWidget: (_, __, ___) => Container(color: kLightGrey, child: const Icon(Icons.local_drink_rounded, size: 36, color: kGrey))),
              // Gradient overlay
              Positioned(bottom: 0, left: 0, right: 0, child: Container(height: 40,
                decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.3)])))),
              // Type badge
              Positioned(top: 8, left: 8, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite.withOpacity(0.92), borderRadius: BorderRadius.circular(8)),
                child: Text(type == 'fizzy' ? 'Fizzy' : 'Fresh', style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700)))),
            ]),
          )),
          Padding(padding: const EdgeInsets.fromLTRB(12, 10, 12, 12), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(size, style: const TextStyle(color: kGrey, fontSize: 11)),
              const SizedBox(height: 6),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('KES ${_fmt.format(price)}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w900, fontSize: 14)),
                GestureDetector(
                  onTap: () { context.read<CartService>().add(id: id, name: name, size: size, type: type, price: price, image: image);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$name added to cart'), backgroundColor: kPrimary, behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 1))); },
                  child: Container(width: 30, height: 30, decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight]), borderRadius: BorderRadius.circular(9)),
                    child: const Icon(Icons.add_rounded, color: kWhite, size: 18))),
              ]),
            ],
          )),
        ]),
      ),
    );
  }
}



