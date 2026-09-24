import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme.dart';

class SubscriptionsScreen extends StatelessWidget {
  const SubscriptionsScreen({super.key});

  static final _plans = [
    _Plan(name: 'Jaba Reset', tagline: '7-Day Cleanse', price: 5500, bottles: 7,
      description: 'A full week of cold pressed detox. Delivered daily, freshly bottled.',
      features: ['7 bottles delivered daily', 'Personalised flavour selection', 'Free same-day delivery', 'Wellness check-in messages'],
      emoji: 'xR', color: const Color(0xFF4A9B6F), popular: false),
    _Plan(name: 'Morning Energy', tagline: 'Daily Productivity Fuel', price: 4200, bottles: 7,
      description: 'Start every morning with cold pressed energy. Citrus-forward blends for focus.',
      features: ['7 energy-boosting bottles', 'Lemon Ginger + Passion focus', 'Delivered before 8am', 'Free branded cooler bag'],
      emoji: 'a', color: const Color(0xFFE8A838), popular: true),
    _Plan(name: 'Immunity Booster', tagline: 'Stay Protected', price: 4800, bottles: 7,
      description: 'Vitamin-packed blends designed to keep your immune system strong.',
      features: ['7 immunity-focused bottles', 'Dawa + Berry Mix rotation', 'Weekly wellness tips', 'Priority delivery slots'],
      emoji: 'x:️', color: const Color(0xFFC44D7B), popular: false),
    _Plan(name: 'Gym Recovery', tagline: 'Post-Workout Fuel', price: 5000, bottles: 7,
      description: 'Replenish, recover, rebuild. Designed for active lifestyles.',
      features: ['7 recovery-optimised bottles', 'High-antioxidant blends', 'Protein-pairing guide', 'Gym bag delivery option'],
      emoji: 'x', color: const Color(0xFF6B2D5B), popular: false),
    _Plan(name: 'Office Wellness', tagline: 'Team Productivity', price: 12000, bottles: 20,
      description: 'Keep your team energised and healthy. Perfect for startups and offices.',
      features: ['20 bottles per week', 'Mixed flavour selection', 'Delivered to your office', 'Branded fridge stocking', 'Monthly wellness report'],
      emoji: 'ܬ️', color: const Color(0xFFD4A030), popular: false),
  ];

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'en');
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => context.pop()),
        title: const Text('Subscription Plans'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF2D6A4F), Color(0xFF1B4332)]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Subscribe & Save 20%', style: TextStyle(color: kWhite, fontSize: 22, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('Predictable wellness, delivered daily.\nNever run out of fresh juice again.', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13, height: 1.5)),
            ]),
          ),
          const SizedBox(height: 24),

          // Plans
          ..._plans.map((plan) => _PlanCard(plan: plan, fmt: fmt, isDark: isDark)),

          // Custom plan CTA
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: isDark ? kDarkSoft : kDark, borderRadius: BorderRadius.circular(20)),
            child: Column(children: [
              const Text('Need a Custom Plan?', style: TextStyle(color: kWhite, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Gym, office, or event  we create\ncustom wellness packages.', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => _openWhatsApp('Hi Jaba Waba! I\'d like a custom subscription plan.'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(12)),
                  child: const Text('x Let\'s Talk', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  static void _openWhatsApp(String message) {
    final url = 'https://wa.me/254729844064?text=${Uri.encodeComponent(message)}';
    launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }
}

class _PlanCard extends StatelessWidget {
  final _Plan plan;
  final NumberFormat fmt;
  final bool isDark;
  const _PlanCard({required this.plan, required this.fmt, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        border: plan.popular ? Border.all(color: kGold, width: 2) : null,
        boxShadow: plan.popular ? [BoxShadow(color: kGold.withOpacity(0.15), blurRadius: 16)] : null,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (plan.popular)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(8)),
            child: const Text('⭐ MOST POPULAR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800)),
          ),
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: plan.color.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
            child: Center(child: Text(plan.emoji, style: const TextStyle(fontSize: 22))),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(plan.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            Text(plan.tagline, style: TextStyle(fontSize: 12, color: plan.color, fontWeight: FontWeight.w600)),
          ])),
        ]),
        const SizedBox(height: 14),
        Text(plan.description, style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : kGrey, height: 1.4)),
        const SizedBox(height: 14),
        ...plan.features.map((f) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            Icon(Icons.check_circle, size: 16, color: plan.color),
            const SizedBox(width: 8),
            Text(f, style: const TextStyle(fontSize: 12)),
          ]),
        )),
        const SizedBox(height: 16),
        Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('KES ${fmt.format(plan.price)}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: plan.color)),
            Text('/week ⬢ ${plan.bottles} bottles', style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : kGrey)),
          ]),
          const Spacer(),
          GestureDetector(
            onTap: () => SubscriptionsScreen._openWhatsApp(
              'Hi Jaba Waba! I\'d like to subscribe to the *${plan.name}* plan (KES ${fmt.format(plan.price)}/week - ${plan.bottles} bottles).\n\nPlease set me up!'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(color: plan.color, borderRadius: BorderRadius.circular(12),
                boxShadow: [BoxShadow(color: plan.color.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))]),
              child: const Text('Subscribe', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
        ]),
      ]),
    );
  }
}

class _Plan {
  final String name, tagline, description, emoji;
  final int price, bottles;
  final List<String> features;
  final Color color;
  final bool popular;
  const _Plan({required this.name, required this.tagline, required this.price, required this.bottles, required this.description, required this.features, required this.emoji, required this.color, required this.popular});
}



