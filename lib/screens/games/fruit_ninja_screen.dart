import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';

class FruitNinjaScreen extends StatefulWidget {
  const FruitNinjaScreen({super.key});
  @override
  State<FruitNinjaScreen> createState() => _FruitNinjaScreenState();
}

class _FruitNinjaScreenState extends State<FruitNinjaScreen> {
  final _rng = Random();
  final List<_Fruit> _fruits = [];
  final List<Offset> _trail = [];
  int _score = 0;
  int _lives = 3;
  bool _playing = false;
  bool _gameOver = false;
  Timer? _spawnTimer, _tickTimer;
  Size _screenSize = Size.zero;

  static const _goodFruitNames = ['Apple','Strawberry','Grape','Orange','Mango','Lemon','Melon','Kiwi','Peach','Cherry'];
  static const _goodFruitColors = [Colors.red, Colors.pink, Colors.purple, Colors.orange, Colors.amber, Colors.yellow, Colors.green, Colors.lightGreen, Colors.deepOrange, Colors.redAccent];
  static const _badFruitNames = ['Skull','Poison'];
  static const _badFruitColors = [Colors.grey, Colors.teal];

  void _start() {
    _fruits.clear();
    _trail.clear();
    _score = 0;
    _lives = 3;
    _playing = true;
    _gameOver = false;
    setState(() {});
    _startSpawning();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _startSpawning() {
    _spawnTimer?.cancel();
    final level = _score ~/ 100;
    final interval = (900 - level * 100).clamp(300, 900);
    _spawnTimer = Timer.periodic(Duration(milliseconds: interval), (_) => _spawn());
  }

  void _spawn() {
    if (!_playing || _screenSize == Size.zero) return;
    final w = _screenSize.width;
    final h = _screenSize.height;
    final level = _score ~/ 100;
    final badChance = (0.15 + level * 0.05).clamp(0.15, 0.45);
    final isBad = _rng.nextDouble() < badChance;

    final goodIdx = _rng.nextInt(_goodFruitNames.length);
    final badIdx = _rng.nextInt(_badFruitNames.length);

    // Launch from bottom, random x position, upward velocity
    _fruits.add(_Fruit(
      name: isBad ? _badFruitNames[badIdx] : _goodFruitNames[goodIdx],
      color: isBad ? _badFruitColors[badIdx] : _goodFruitColors[goodIdx],
      x: 40 + _rng.nextDouble() * (w - 80),
      y: h + 30,
      vx: (_rng.nextDouble() - 0.5) * 4,
      vy: -(h * 0.018 + _rng.nextDouble() * h * 0.006),
      isBad: isBad,
    ));
  }

  void _tick() {
    if (!_playing || _screenSize == Size.zero) return;
    final h = _screenSize.height;
    setState(() {
      for (final f in _fruits) {
        f.x += f.vx;
        f.y += f.vy;
        f.vy += 0.45; // gravity
        if (f.sliced) f.fade += 1;
      }
      // Missed fruits that fell back below screen
      for (final f in _fruits.toList()) {
        if (!f.sliced && !f.isBad && f.y > h + 60 && f.vy > 0) {
          f.sliced = true;
          _lives--;
          if (_lives <= 0) _end();
        }
      }
      // Clean up
      _fruits.removeWhere((f) => f.fade > 8 || (f.sliced && f.y > h + 100));
      // Trim trail
      if (_trail.length > 20) _trail.removeRange(0, _trail.length - 20);
    });
  }

  void _onPanUpdate(DragUpdateDetails d) {
    if (!_playing) return;
    final pos = d.localPosition;
    _trail.add(pos);
    for (final f in _fruits) {
      if (f.sliced) continue;
      if ((pos - Offset(f.x, f.y)).distance < 38) {
        HapticFeedback.lightImpact();
        f.sliced = true;
        if (f.isBad) { _lives--; if (_lives <= 0) _end(); }
        else { _score += 10; if (_score % 100 == 0) _startSpawning(); }
        setState(() {});
        break;
      }
    }
  }

  void _onPanEnd(_) => setState(() => _trail.clear());

  void _end() {
    _playing = false;
    _gameOver = true;
    _spawnTimer?.cancel();
    _tickTimer?.cancel();
    HapticFeedback.heavyImpact();
    _saveScore();
  }

  Future<void> _saveScore() async {
    final prefs = await SharedPreferences.getInstance();
    final best = prefs.getInt('fruit_ninja_best') ?? 0;
    if (_score > best) await prefs.setInt('fruit_ninja_best', _score);
    await prefs.setInt('game_points', (prefs.getInt('game_points') ?? 0) + (_score ~/ 10));
  }

  @override
  void dispose() { _spawnTimer?.cancel(); _tickTimer?.cancel(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: const Color(0xFF0a0a1a),
      body: GestureDetector(
        onPanUpdate: _onPanUpdate,
        onPanEnd: _onPanEnd,
        behavior: HitTestBehavior.opaque,
        child: Stack(children: [
          // Background gradient
          Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF0a0a2a), Color(0xFF1a0a1a)]))),
          // Slash trail
          if (_trail.length > 1) CustomPaint(size: Size.infinite, painter: _SlashPainter(_trail)),
          // Fruits
          ..._fruits.map((f) => Positioned(left: f.x - 28, top: f.y - 28,
            child: Opacity(opacity: f.sliced ? (1 - f.fade / 8).clamp(0.0, 1.0) : 1.0,
              child: Transform.scale(scale: f.sliced ? 1.3 : 1.0,
                child: Container(
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    color: f.color.withOpacity(0.85),
                    shape: BoxShape.circle,
                  ),
                  child: Center(child: Text(f.name[0], style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900))),
                ))))),
          // Splash effects for sliced
          ..._fruits.where((f) => f.sliced && f.fade < 4 && !f.isBad).map((f) => Positioned(left: f.x - 20, top: f.y - 10,
            child: Text('+10', style: TextStyle(color: kGold.withOpacity(1 - f.fade / 4), fontSize: 18, fontWeight: FontWeight.w900)))),
          // HUD top
          SafeArea(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(children: [
              GestureDetector(onTap: () => Navigator.pop(context),
                child: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), shape: BoxShape.circle),
                  child: const Icon(Icons.close, color: kWhite, size: 20))),
              const Spacer(),
              if (_playing) ...[
                Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                  child: Text('$_score', style: const TextStyle(color: kWhite, fontSize: 20, fontWeight: FontWeight.w900))),
                const SizedBox(width: 12),
                ...List.generate(3, (i) => Padding(padding: const EdgeInsets.only(left: 3),
                  child: Icon(Icons.favorite, size: 22, color: i < _lives ? kError : Colors.white24))),
              ],
            ]))),
          // Start / Game Over overlay
          if (!_playing) Center(child: Container(
            padding: const EdgeInsets.all(40), margin: const EdgeInsets.all(40),
            decoration: BoxDecoration(color: Colors.black.withOpacity(0.85), borderRadius: BorderRadius.circular(28)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(_gameOver ? Icons.flash_on : Icons.local_dining, size: 64, color: _gameOver ? kGold : kAccent),
              const SizedBox(height: 16),
              Text(_gameOver ? 'Game Over!' : 'Fruit Slice', style: const TextStyle(color: kWhite, fontSize: 26, fontWeight: FontWeight.w900)),
              if (_gameOver) ...[
                const SizedBox(height: 12),
                Text('$_score', style: const TextStyle(color: kGold, fontSize: 48, fontWeight: FontWeight.w900)),
                Text('+${_score ~/ 10} loyalty points', style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13)),
              ] else ...[
                const SizedBox(height: 12),
                Text('Swipe your finger to slice fruits\nAvoid the rotten ones!', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 14), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 28),
              ElevatedButton(onPressed: _start, style: ElevatedButton.styleFrom(backgroundColor: kAccent, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16)),
                child: Text(_gameOver ? 'Play Again' : 'START', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18))),
            ]))),
        ]),
      ),
    );
  }
}

class _Fruit {
  String name;
  Color color;
  double x, y, vx, vy;
  bool isBad, sliced;
  int fade;
  _Fruit({required this.name, required this.color, required this.x, required this.y, required this.vx, required this.vy, this.isBad = false, this.sliced = false, this.fade = 0});
}

class _SlashPainter extends CustomPainter {
  final List<Offset> points;
  _SlashPainter(this.points);
  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;
    for (int i = 1; i < points.length; i++) {
      final opacity = i / points.length;
      final width = 2.0 + (i / points.length) * 4;
      canvas.drawLine(points[i - 1], points[i], Paint()..color = Colors.white.withOpacity(opacity * 0.8)..strokeWidth = width..strokeCap = StrokeCap.round);
    }
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
