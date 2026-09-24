import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), actions: [
        IconButton(icon: const Icon(Icons.settings_rounded, size: 22), onPressed: () => context.push('/settings')),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Avatar card
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kDark, kDarkSoft]), borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            CircleAvatar(radius: 30, backgroundColor: kPrimary,
              child: Text(auth.isLoggedIn ? (auth.displayName.isNotEmpty ? auth.displayName[0].toUpperCase() : auth.email.isNotEmpty ? auth.email[0].toUpperCase() : 'J') : 'G', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kWhite))),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(auth.isLoggedIn ? (auth.displayName.isNotEmpty ? auth.displayName : auth.email.isNotEmpty ? auth.email : auth.user?.phoneNumber ?? 'Customer') : 'Guest User',
                style: const TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 4),
              Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: kGold.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.eco, size: 12, color: kGold),
                  SizedBox(width: 4),
                  Text('Fresh Starter', style: TextStyle(color: kGold, fontSize: 11, fontWeight: FontWeight.w700)),
                ])),
            ])),
          ])),
        const SizedBox(height: 24),
        _tile(context, Icons.stars_rounded, 'Loyalty & Rewards', 'Earn points, unlock perks', kGold, () => context.push('/loyalty')),
        _tile(context, Icons.card_giftcard_rounded, 'Refer & Earn', 'Give KES 100, get KES 100', kAccent, () => context.push('/referral')),
        _tile(context, Icons.games_rounded, 'Mini Games', 'Play daily, win rewards', kBerry, () => context.push('/games')),
        _tile(context, Icons.spa_rounded, 'Wellness Tips', 'Fuel your body right', kPrimary, () => context.push('/wellness')),
        _tile(context, Icons.feedback_rounded, 'Give Feedback', 'Help us improve', kSuccess, () => context.push('/feedback')),
        _tile(context, Icons.location_on_rounded, 'Saved Addresses', 'Manage delivery locations', kGrey, () => context.push('/addresses')),
        _tile(context, Icons.notifications_rounded, 'Notifications', 'Order updates & offers', kGrey, () => context.push('/notifications')),
        const SizedBox(height: 20),
        if (auth.isLoggedIn)
          Center(child: TextButton(onPressed: () { auth.signOut(); context.go('/login'); },
            child: const Text('Sign Out', style: TextStyle(color: kError, fontWeight: FontWeight.w600))))
        else
          SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => context.go('/login'), child: const Text('Sign In'))),
      ]),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, String sub, Color color, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        Container(width: 44, height: 44, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, color: color, size: 22)),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          Text(sub, style: const TextStyle(color: kGrey, fontSize: 11)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: kGrey, size: 18),
      ])),
  );
}
