import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FruitNinjaScreen extends StatefulWidget {
  const FruitNinjaScreen({super.key});
  @override
  State<FruitNinjaScreen> createState() => _FruitNinjaScreenState();
}

class _FruitNinjaScreenState extends State<FruitNinjaScreen> with SingleTickerProviderStateMixin {
  final _rng = Random();
  final List<_Fruit> _fruits = [];
  final List<_SlicedHalf> _slicedHalves = [];
  final List<Offset> _bladeTrail = [];
  
  int _score = 0;
  int _combo = 0;
  int _maxCombo = 0;
  int _lives = 3;
  bool _playing = false;
  bool _gameOver = false;
  Timer? _spawnTimer, _physicsTimer, _comboResetTimer;
  Size _screenSize = Size.zero;
  int _bestScore = 0;
  
  late AnimationController _popupController;
  
  static const List<_FruitType> _fruitTypes = [
    _FruitType('🍎', Color(0xFFFFCDD2)),
    _FruitType('🍊', Color(0xFFFFE0B2)),
    _FruitType('🍋', Color(0xFFFFF9C4)),
    _FruitType('🍉', Color(0xFFEF5350)),
    _FruitType('🍇', Color(0xFFE1BEE7)),
    _FruitType('🍓', Color(0xFFF8BBD9)),
    _FruitType('🥝', Color(0xFFC5E1A5)),
    _FruitType('🍑', Color(0xFFFFCCBC)),
    _FruitType('🍍', Color(0xFFFFECB3)),
    _FruitType('🥭', Color(0xFFFFE082)),
  ];
  
  static const _bomb = _FruitType('💣', Color(0xFF263238));

  @override
  void initState() {
    super.initState();
    _loadBest();
    _popupController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    )..forward();
  }

  Future<void> _loadBest() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _bestScore = prefs.getInt('fruit_ninja_best') ?? 0);
  }

  void _startGame() {
    _fruits.clear();
    _slicedHalves.clear();
    _bladeTrail.clear();
    _score = 0;
    _combo = 0;
    _maxCombo = 0;
    _lives = 3;
    _playing = true;
    _gameOver = false;
    setState(() {});
    
    _scheduleNextSpawn();
    _physicsTimer = Timer.periodic(const Duration(milliseconds: 16), (_) => _updatePhysics());
  }

  int get _level => (_score ~/ 100).clamp(0, 10);
  
  void _scheduleNextSpawn() {
    if (!_playing) return;
    final interval = (1500 - (_level * 50)).clamp(800, 1500) + _rng.nextInt(300);
    _spawnTimer?.cancel();
    _spawnTimer = Timer(Duration(milliseconds: interval), () {
      if (_playing) { _spawnWave(); _scheduleNextSpawn(); }
    });
  }

  void _spawnWave() {
    if (!_playing || _screenSize == Size.zero) return;
    final w = _screenSize.width;
    final h = _screenSize.height;
    final count = 1 + _rng.nextInt(2 + (_level ~/ 4).clamp(0, 2));
    final bombChance = (0.05 + _level * 0.007).clamp(0.05, 0.12);
    
    for (int i = 0; i < count; i++) {
      final isBomb = _rng.nextDouble() < bombChance;
      final type = isBomb ? _bomb : _fruitTypes[_rng.nextInt(_fruitTypes.length)];
      final zoneWidth = w / count;
      final startX = i * zoneWidth + 30 + _rng.nextDouble() * (zoneWidth - 60);
      final targetHeight = h * 0.85;
      final baseVy = -sqrt(2 * 0.4 * targetHeight);
      
      _fruits.add(_Fruit(
        type: type,
        x: startX,
        y: h + 60,
        vx: -(startX - w / 2) / (w / 2) * 1.5 + (_rng.nextDouble() - 0.5) * 2,
        vy: baseVy + (_rng.nextDouble() - 0.5) * 3,
        rotation: _rng.nextDouble() * pi * 2,
        rotationSpeed: (_rng.nextDouble() - 0.5) * 6,
        size: 70 + _rng.nextDouble() * 15,
        isBomb: isBomb,
      ));
    }
  }

  void _updatePhysics() {
    if (!_playing && !_gameOver) return;
    if (!mounted) return;
    
    final h = _screenSize.height;
    final w = _screenSize.width;
    
    for (final f in _fruits) {
      f.x += f.vx;
      f.y += f.vy;
      f.vy += 0.4;
      f.rotation += f.rotationSpeed * 0.016;
      if (f.x < 30 || f.x > w - 30) {
        f.vx = -f.vx * 0.5;
        f.x = f.x.clamp(30, w - 30);
      }
    }
    
    bool lostLife = false;
    _fruits.removeWhere((f) {
      if (!f.sliced && !f.isBomb && f.y > h + 80 && f.vy > 0) {
        _lives--;
        _combo = 0;
        lostLife = true;
        return true;
      }
      return f.sliced || (f.y > h + 150 && f.vy > 0);
    });
    
    if (lostLife) {
      HapticFeedback.mediumImpact();
      if (_lives <= 0) _endGame();
    }
    
    _slicedHalves.removeWhere((half) {
      half.x += half.vx;
      half.y += half.vy;
      half.vy += 0.5;
      half.rotation += half.rotationSpeed * 0.016;
      half.alpha -= 0.015;
      return half.alpha <= 0 || half.y > h + 100;
    });
    
    if (_bladeTrail.length > 20) {
      _bladeTrail.removeRange(0, _bladeTrail.length - 20);
    }
    
    setState(() {});
  }

  void _onPanStart(DragStartDetails d) {
    _bladeTrail.clear();
    _bladeTrail.add(d.localPosition);
  }
  
  void _onPanUpdate(DragUpdateDetails d) {
    if (!_playing) return;
    final pos = d.localPosition;
    _bladeTrail.add(pos);
    
    for (final f in _fruits) {
      if (f.sliced) continue;
      final dist = (pos - Offset(f.x, f.y)).distance;
      if (dist < f.size / 2 + 20) {
        _sliceFruit(f, d.delta);
      }
    }
  }

  void _onPanEnd(DragEndDetails d) {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _bladeTrail.clear());
    });
  }

  void _sliceFruit(_Fruit fruit, Offset sliceDir) {
    if (fruit.sliced) return;
    HapticFeedback.lightImpact();
    
    if (fruit.isBomb) {
      HapticFeedback.heavyImpact();
      _endGame();
      return;
    }
    
    fruit.sliced = true;
    _score += 10;
    _combo++;
    if (_combo > _maxCombo) _maxCombo = _combo;
    if (_combo >= 3) _score += _combo * 2;
    
    _comboResetTimer?.cancel();
    _comboResetTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _combo = 0);
    });
    
    final angle = atan2(sliceDir.dy, sliceDir.dx);
    final perpAngle = angle + pi / 2;
    final speed = 5 + _rng.nextDouble() * 3;
    
    for (final isLeft in [true, false]) {
      final sign = isLeft ? 1.0 : -1.0;
      _slicedHalves.add(_SlicedHalf(
        emoji: fruit.type.emoji,
        x: fruit.x + sign * 10,
        y: fruit.y,
        vx: sign * cos(perpAngle) * speed + fruit.vx * 0.5,
        vy: sign * sin(perpAngle) * speed + fruit.vy * 0.3 - 4,
        rotation: fruit.rotation,
        rotationSpeed: fruit.rotationSpeed + sign * 4,
        size: fruit.size,
        isLeft: isLeft,
      ));
    }
  }

  void _endGame() {
    _playing = false;
    _gameOver = true;
    _spawnTimer?.cancel();
    _comboResetTimer?.cancel();
    HapticFeedback.heavyImpact();
    _saveScore();
    _popupController.reset();
    _popupController.forward();
  }

  Future<void> _saveScore() async {
    final prefs = await SharedPreferences.getInstance();
    if (_score > _bestScore) {
      await prefs.setInt('fruit_ninja_best', _score);
      _bestScore = _score;
    }
    await prefs.setInt('game_points', (prefs.getInt('game_points') ?? 0) + (_score ~/ 10));
  }

  @override
  void dispose() {
    _spawnTimer?.cancel();
    _physicsTimer?.cancel();
    _comboResetTimer?.cancel();
    _popupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Wood background with green tint
          ColorFiltered(
            colorFilter: const ColorFilter.mode(Color(0xFF2D4A2D), BlendMode.multiply),
            child: Image.asset('assets/images/games/fruit/wood_cutting_board.jpg', fit: BoxFit.cover),
          ),
          
          // Vignette
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.2,
                colors: [Colors.transparent, Colors.black.withOpacity(0.5)],
              ),
            ),
          ),
          
          // Game area with gesture detection
          GestureDetector(
            onPanStart: _onPanStart,
            onPanUpdate: _onPanUpdate,
            onPanEnd: _onPanEnd,
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                // Blade trail
                if (_bladeTrail.length > 1)
                  CustomPaint(painter: _BladeTrailPainter(_bladeTrail), size: Size.infinite),
                
                // Fruits
                ..._fruits.where((f) => !f.sliced).map((f) => Positioned(
                  left: f.x - f.size / 2,
                  top: f.y - f.size / 2,
                  child: Transform.rotate(
                    angle: f.rotation,
                    child: Text(f.type.emoji, style: TextStyle(fontSize: f.size)),
                  ),
                )),
                
                // Sliced halves
                ..._slicedHalves.map((h) => Positioned(
                  left: h.x - h.size / 2,
                  top: h.y - h.size / 2,
                  child: Opacity(
                    opacity: h.alpha.clamp(0.0, 1.0),
                    child: Transform.rotate(
                      angle: h.rotation,
                      child: ClipRect(
                        clipper: _HalfClipper(h.isLeft),
                        child: Text(h.emoji, style: TextStyle(fontSize: h.size)),
                      ),
                    ),
                  ),
                )),
              ],
            ),
          ),
          
          // HUD at top - SafeArea ensures proper positioning
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Close button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                      child: const Icon(Icons.close, color: Colors.white, size: 22),
                    ),
                  ),
                  const Spacer(),
                  if (_playing) ...[
                    // Score
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.amber, size: 20),
                          const SizedBox(width: 6),
                          Text('$_score', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Lives
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(3, (i) => Padding(
                          padding: EdgeInsets.only(left: i > 0 ? 2 : 0),
                          child: Icon(
                            i < _lives ? Icons.favorite : Icons.favorite_border,
                            color: i < _lives ? Colors.red : Colors.white38,
                            size: 20,
                          ),
                        )),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          
          // Combo display below HUD
          if (_combo >= 3 && _playing)
            Positioned(
              top: MediaQuery.of(context).padding.top + 70,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF4CAF50),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.5), blurRadius: 10)],
                  ),
                  child: Text('${_combo}x COMBO!', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                ),
              ),
            ),
          
          // Popup overlay
          if (!_playing) _buildPopup(),
        ],
      ),
    );
  }

  Widget _buildPopup() {
    return AnimatedBuilder(
      animation: _popupController,
      builder: (context, _) {
        final scale = Curves.elasticOut.transform(_popupController.value);
        final opacity = Curves.easeOut.transform(_popupController.value.clamp(0.0, 1.0));
        
        return Container(
          color: Colors.black.withOpacity(opacity * 0.7),
          child: Center(
            child: Transform.scale(
              scale: 0.5 + scale * 0.5,
              child: Opacity(
                opacity: opacity,
                child: Container(
                  margin: const EdgeInsets.all(32),
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: Colors.black54, blurRadius: 30)],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _gameOver ? 'GAME OVER' : 'FRUIT SLICE',
                        style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 20),
                      
                      if (_gameOver) ...[
                        Text('$_score', style: const TextStyle(color: Colors.amber, fontSize: 60, fontWeight: FontWeight.w900)),
                        if (_maxCombo >= 3)
                          Text('Best Combo: ${_maxCombo}x', style: TextStyle(color: Colors.green[200], fontSize: 16)),
                        const SizedBox(height: 8),
                        Text('+${_score ~/ 10} points', style: const TextStyle(color: Colors.white60, fontSize: 14)),
                        if (_score >= _bestScore && _score > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(12)),
                            child: const Text('NEW BEST!', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.w900)),
                          ),
                        Text('Best: $_bestScore', style: const TextStyle(color: Colors.white38, fontSize: 14)),
                      ] else ...[
                        const Text('🗡️', style: TextStyle(fontSize: 50)),
                        const SizedBox(height: 12),
                        const Text('Swipe to slice fruits!\nAvoid bombs 💣',
                          style: TextStyle(color: Colors.white70, fontSize: 16), textAlign: TextAlign.center),
                        Text('Best: $_bestScore', style: const TextStyle(color: Colors.white38, fontSize: 14)),
                      ],
                      
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: _startGame,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                        ),
                        child: Text(_gameOver ? 'PLAY AGAIN' : 'START', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BladeTrailPainter extends CustomPainter {
  final List<Offset> trail;
  _BladeTrailPainter(this.trail);

  @override
  void paint(Canvas canvas, Size size) {
    if (trail.length < 2) return;
    for (int i = 1; i < trail.length; i++) {
      final t = i / trail.length;
      final glowPaint = Paint()
        ..color = Colors.white.withOpacity(t * 0.4)
        ..strokeWidth = 12 * t
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawLine(trail[i - 1], trail[i], glowPaint);
      final corePaint = Paint()
        ..color = Colors.white.withOpacity(t * 0.9)
        ..strokeWidth = 2 + t * 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(trail[i - 1], trail[i], corePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BladeTrailPainter old) => true;
}

class _HalfClipper extends CustomClipper<Rect> {
  final bool isLeft;
  _HalfClipper(this.isLeft);

  @override
  Rect getClip(Size size) {
    return isLeft 
      ? Rect.fromLTWH(0, 0, size.width / 2, size.height)
      : Rect.fromLTWH(size.width / 2, 0, size.width / 2, size.height);
  }

  @override
  bool shouldReclip(covariant CustomClipper<Rect> oldClipper) => false;
}

class _FruitType {
  final String emoji;
  final Color juiceColor;
  const _FruitType(this.emoji, this.juiceColor);
}

class _Fruit {
  final _FruitType type;
  double x, y, vx, vy, rotation, rotationSpeed, size;
  bool sliced, isBomb;
  _Fruit({required this.type, required this.x, required this.y, required this.vx, required this.vy,
    required this.rotation, required this.rotationSpeed, required this.size, this.sliced = false, this.isBomb = false});
}

class _SlicedHalf {
  final String emoji;
  double x, y, vx, vy, rotation, rotationSpeed, size, alpha;
  final bool isLeft;
  _SlicedHalf({required this.emoji, required this.x, required this.y, required this.vx, required this.vy,
    required this.rotation, required this.rotationSpeed, required this.size, required this.isLeft, this.alpha = 1.0});
}
