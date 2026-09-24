import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';
import 'sudoku_screen.dart';
import 'fruit_ninja_screen.dart';
import 'spin_wheel_screen.dart';
import 'chess_screen.dart';
import 'crossword_screen.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});
  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  int _totalPoints = 0;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _totalPoints = prefs.getInt('game_points') ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mini Games'), leading: BackButton(onPressed: () => context.pop()),
        actions: [Container(margin: const EdgeInsets.only(right: 16), padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(color: kGold.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.stars_rounded, size: 16, color: kGold),
            const SizedBox(width: 4),
            Text('$_totalPoints pts', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: kGold)),
          ]))]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        // Spin Wheel - featured
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SpinWheelScreen())).then((_) => _load()),
          child: Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1A1A2E), Color(0xFF16213E)]), borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: kDark.withOpacity(0.3), blurRadius: 16, offset: const Offset(0, 6))]),
            child: Row(children: [
              Container(width: 64, height: 64, decoration: const BoxDecoration(
                gradient: SweepGradient(colors: [kPrimary, kGold, kAccent, kError, kSuccess, kPrimary]),
                shape: BoxShape.circle),
                child: Container(margin: const EdgeInsets.all(4), decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF1A1A2E)),
                  child: const Center(child: Icon(Icons.attractions_rounded, color: kGold, size: 28)))),
              const SizedBox(width: 16),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Daily Spin Wheel', style: TextStyle(color: kWhite, fontWeight: FontWeight.w900, fontSize: 18)),
                SizedBox(height: 4),
                Text('Win free delivery, discounts & points!', style: TextStyle(color: Colors.white54, fontSize: 12)),
              ])),
              Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: kGold, borderRadius: BorderRadius.circular(10)),
                child: const Text('Spin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13))),
            ])),
        ),
        const SizedBox(height: 16),
        // Game cards
        _gameCard(Icons.castle_rounded, 'Chess', 'Classic strategy game', const Color(0xFF4A3728), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChessScreen()))),
        _gameCard(Icons.grid_on_rounded, 'Sudoku', 'Solve puzzles, earn 5 pts', kPrimary, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SudokuScreen())).then((_) => _load())),
        _gameCard(Icons.local_dining_rounded, 'Fruit Slice', 'Swipe to slice, earn points', kAccent, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FruitNinjaScreen())).then((_) => _load())),
        _gameCard(Icons.abc_rounded, 'Word Search', 'Find hidden juice words', const Color(0xFF0077B6), () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CrosswordScreen()))),
        _gameCard(Icons.style_rounded, 'Memory Match', 'Coming soon', kGrey, null),
      ]),
    );
  }

  Widget _gameCard(IconData icon, String title, String sub, Color color, VoidCallback? onTap) => GestureDetector(
    onTap: onTap,
    child: Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)]),
      child: Row(children: [
        Container(width: 52, height: 52, decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
          child: Center(child: Icon(icon, color: color, size: 26))),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 2),
          Text(sub, style: const TextStyle(color: kGrey, fontSize: 12)),
        ])),
        if (onTap != null) Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
          child: Text('Play', style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)))
        else Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(color: kLightGrey, borderRadius: BorderRadius.circular(8)),
          child: const Text('Soon', style: TextStyle(fontSize: 11, color: kGrey, fontWeight: FontWeight.w600))),
      ])),
  );
}
