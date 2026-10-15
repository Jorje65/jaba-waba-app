import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api.dart';
import '../../theme.dart';

class HydrationScreen extends StatefulWidget {
  const HydrationScreen({super.key});
  @override
  State<HydrationScreen> createState() => _HydrationScreenState();
}

class _HydrationScreenState extends State<HydrationScreen> {
  int _streak = 0;
  int _todayGlasses = 0;
  int _todayJuices = 0;
  bool _loggedToday = false;
  List<String> _badges = [];

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final lastLog = prefs.getString('hydration_last_log') ?? '';
    setState(() {
      _streak = prefs.getInt('hydration_streak') ?? 0;
      _todayGlasses = prefs.getInt('hydration_glasses_$today') ?? 0;
      _todayJuices = prefs.getInt('hydration_juices_$today') ?? 0;
      _loggedToday = lastLog == today;
      _badges = prefs.getStringList('hydration_badges') ?? [];
    });
  }

  Future<void> _logWater() async {
    HapticFeedback.lightImpact();
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _todayGlasses++;
    await prefs.setInt('hydration_glasses_$today', _todayGlasses);
    await _checkStreak(prefs, today);
    _emitHydration('water', _todayGlasses, prefs);
    setState(() {});
  }

  Future<void> _logJuice() async {
    HapticFeedback.lightImpact();
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _todayJuices++;
    await prefs.setInt('hydration_juices_$today', _todayJuices);
    await _checkStreak(prefs, today);
    _emitHydration('juice', _todayJuices, prefs);
    setState(() {});
  }

  // Fire-and-forget: send hydration engagement to the backend signal spine so it
  // no longer dies in local storage. Never blocks or throws.
  void _emitHydration(String kind, int count, SharedPreferences prefs) {
    try {
      final customerId = prefs.getString('customer_id');
      // ignore: use_build_context_synchronously
      context.read<ApiService>().postSignal(
        'hydration.logged',
        {'kind': kind, 'count': count, 'streak': _streak},
        customerId: customerId,
      );
    } catch (_) {}
  }

  Future<void> _checkStreak(SharedPreferences prefs, String today) async {
    final lastLog = prefs.getString('hydration_last_log') ?? '';
    if (lastLog != today) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1)).toIso8601String().substring(0, 10);
      _streak = (lastLog == yesterday) ? _streak + 1 : 1;
      await prefs.setInt('hydration_streak', _streak);
      await prefs.setString('hydration_last_log', today);
      _loggedToday = true;
      // Award badges
      if (_streak >= 7 && !_badges.contains('7day')) { _badges.add('7day'); await prefs.setStringList('hydration_badges', _badges); }
      if (_streak >= 30 && !_badges.contains('30day')) { _badges.add('30day'); await prefs.setStringList('hydration_badges', _badges); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hydration Streak'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        // Streak card
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF0077B6), Color(0xFF00B4D8)]),
          borderRadius: BorderRadius.circular(24), boxShadow: [BoxShadow(color: const Color(0xFF0077B6).withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 8))]),
          child: Column(children: [
            const Text('💧', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 8),
            Text('$_streak Day Streak', style: const TextStyle(color: kWhite, fontSize: 28, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(_streak == 0 ? 'Start your streak today!' : _streak >= 7 ? '🔥 You\'re on fire!' : 'Keep it going!',
              style: TextStyle(color: kWhite.withOpacity(0.8), fontSize: 13)),
            const SizedBox(height: 16),
            // Progress to next reward
            Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(7, (i) => Container(
              width: 32, height: 32, margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(color: i < (_streak % 7) ? kWhite : kWhite.withOpacity(0.2), shape: BoxShape.circle),
              child: Center(child: i < (_streak % 7) ? const Icon(Icons.check, size: 16, color: Color(0xFF0077B6)) : null),
            ))),
            const SizedBox(height: 8),
            Text('${7 - (_streak % 7)} days to next reward', style: TextStyle(color: kWhite.withOpacity(0.7), fontSize: 11)),
          ])),
        const SizedBox(height: 24),
        // Today's log
        const Text('Today', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _logCard('💧', 'Water', '$_todayGlasses glasses', _logWater)),
          const SizedBox(width: 12),
          Expanded(child: _logCard('🧃', 'Jaba Waba', '$_todayJuices juices', _logJuice)),
        ]),
        const SizedBox(height: 24),
        // Badges
        const Text('Badges', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 12),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _badge('🌊', '7-Day Streak', _badges.contains('7day')),
          _badge('🏆', '30-Day Streak', _badges.contains('30day')),
          _badge('💎', 'Hydration Master', _streak >= 60),
          _badge('⚡', 'Juice Lover', _todayJuices >= 3),
        ]),
        const SizedBox(height: 24),
        // Rewards info
        Container(padding: EdgeInsets.all(16), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(16)),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Streak Rewards', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            SizedBox(height: 10),
            Text('🎯 7 days → 20 loyalty points', style: TextStyle(fontSize: 13)),
            SizedBox(height: 4),
            Text('🎯 14 days → Free delivery token', style: TextStyle(fontSize: 13)),
            SizedBox(height: 4),
            Text('🎯 30 days → 10% discount code', style: TextStyle(fontSize: 13)),
            SizedBox(height: 4),
            Text('🎯 60 days → VIP status unlock', style: TextStyle(fontSize: 13)),
          ])),
      ]),
    );
  }

  Widget _logCard(String emoji, String label, String count, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(padding: EdgeInsets.all(18), decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(18),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 32)),
        const SizedBox(height: 8),
        Text(count, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 2),
        Text('Tap to log $label', style: const TextStyle(color: kGrey, fontSize: 10)),
      ])),
  );

  Widget _badge(String emoji, String label, bool earned) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(color: earned ? kGold.withOpacity(0.1) : kLightGrey, borderRadius: BorderRadius.circular(12),
      border: earned ? Border.all(color: kGold.withOpacity(0.3)) : null),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(emoji, style: TextStyle(fontSize: 18, color: earned ? null : kGrey)),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: earned ? kGold : kGrey)),
    ]),
  );
}
