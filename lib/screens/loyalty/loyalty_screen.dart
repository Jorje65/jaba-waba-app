import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme.dart';

class LoyaltyScreen extends StatelessWidget {
  const LoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E2A) : kLightGrey;
    return Scaffold(
      appBar: AppBar(title: const Text('Rewards'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        // Points card
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kDark, kDarkSoft]), borderRadius: BorderRadius.circular(24)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Your Points', style: TextStyle(color: kGrey, fontSize: 13)),
            const SizedBox(height: 6),
            const Text('0', style: TextStyle(color: kWhite, fontSize: 36, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: kGold.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.eco, size: 14, color: kGold),
                SizedBox(width: 4),
                Text('Fresh Starter', style: TextStyle(color: kGold, fontWeight: FontWeight.w700, fontSize: 12)),
              ])),
            const SizedBox(height: 16),
            ClipRRect(borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: 0.0, backgroundColor: isDark ? const Color(0xFF2A2A3A) : kLightGrey, color: kGold, minHeight: 6)),
            const SizedBox(height: 8),
            Text('0/500 points to Glow Member', style: TextStyle(color: kGrey.withOpacity(0.7), fontSize: 11)),
          ])),
        const SizedBox(height: 24),
        const Text('How to Earn', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 12),
        _earnTile(Icons.shopping_cart, 'Place an order', '+10 pts per KES 100'),
        _earnTile(Icons.star, 'Rate your rider', '+5 pts'),
        _earnTile(Icons.chat_bubble_outline, 'Give feedback', '+5 pts'),
        _earnTile(Icons.games, 'Play mini-games', '+3 pts'),
        _earnTile(Icons.people, 'Refer a friend', '+50 pts'),
        const SizedBox(height: 24),
        const Text('Tiers', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 12),
        _tierTile(Icons.eco, 'Fresh Starter', '0 pts'),
        _tierTile(Icons.auto_awesome, 'Glow Member', '500 pts'),
        _tierTile(Icons.bolt, 'Energy Insider', '2,000 pts'),
        _tierTile(Icons.workspace_premium, 'Jaba Waba VIP', '5,000 pts'),
      ]),
    );
  }

  static Widget _earnTile(IconData icon, String title, String sub) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: null, borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, size: 22, color: kPrimary),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Text(sub, style: const TextStyle(color: kGrey, fontSize: 11)),
      ])),
    ]),
  );

  static Widget _tierTile(IconData icon, String name, String pts) => Container(
    margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: null, borderRadius: BorderRadius.circular(14)),
    child: Row(children: [
      Icon(icon, size: 22, color: kGold),
      const SizedBox(width: 14),
      Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
      const Spacer(),
      Text(pts, style: const TextStyle(color: kGrey, fontSize: 12)),
    ]),
  );
}
