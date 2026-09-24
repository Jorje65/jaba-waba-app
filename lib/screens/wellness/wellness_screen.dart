import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme.dart';

class WellnessScreen extends StatelessWidget {
  const WellnessScreen({super.key});

  static const _tips = [
    {'title': 'Morning Hydration', 'body': 'Start your day with a cold-pressed juice to kickstart metabolism.', 'product': 'Lemon Mint', 'icon': '💧'},
    {'title': 'Post-Gym Recovery', 'body': 'Replenish electrolytes and reduce inflammation after workouts.', 'product': 'Berry Mix', 'icon': '💪'},
    {'title': 'Focus Fuel', 'body': 'Mint and pineapple sharpen concentration naturally.', 'product': 'Mint Pine', 'icon': '🧠'},
    {'title': 'Immune Boost', 'body': 'Ginger and lemon are nature\'s best defense against colds.', 'product': 'Lemon Ginger (Dawa)', 'icon': '🛡️'},
    {'title': 'Hangover Helper', 'body': 'Rehydrate and detox with citrus and mint after a night out.', 'product': 'Lemon Mint', 'icon': '🍋'},
    {'title': 'Skin Glow', 'body': 'Berries are packed with antioxidants for radiant skin.', 'product': 'Strawberry Hibiscus', 'icon': '✨'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wellness Tips'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView.separated(
        padding: const EdgeInsets.all(16), itemCount: _tips.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) {
          final t = _tips[i];
          return Container(padding: EdgeInsets.all(18), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(t['icon']!, style: const TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Text(t['title']!, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              ]),
              const SizedBox(height: 10),
              Text(t['body']!, style: const TextStyle(color: kGrey, fontSize: 13, height: 1.4)),
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: kPrimary.withOpacity(0.08), borderRadius: BorderRadius.circular(10)),
                child: Text('Try: ${t['product']}', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600, fontSize: 12))),
            ]),
          );
        },
      ),
    );
  }
}
