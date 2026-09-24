import 'dart:math';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _cloudCtrl;
  late AnimationController _bubbleCtrl;
  late AnimationController _logoCtrl;
  late AnimationController _fadeCtrl;
  late Animation<double> _logoScale;
  late Animation<double> _fadeIn;

  @override
  void initState() {
    super.initState();
    // Cloud drift — continuous loop
    _cloudCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();
    // Bubble float — continuous
    _bubbleCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
    // Logo pulse
    _logoCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat(reverse: true);
    _logoScale = Tween<double>(begin: 1.0, end: 1.03).animate(CurvedAnimation(parent: _logoCtrl, curve: Curves.easeInOut));
    // Fade in
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..forward();
    _fadeIn = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);

    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2800));
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('onboarding_complete') ?? false;
    if (!mounted) return;
    context.go(seen ? '/' : '/onboarding');
  }

  @override
  void dispose() {
    _cloudCtrl.dispose();
    _bubbleCtrl.dispose();
    _logoCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(children: [
        // ─── BACKGROUND: Farm image (static) with dark overlay ───
        Container(
          decoration: const BoxDecoration(
            image: DecorationImage(
              image: AssetImage('assets/images/splash_bg.jpg'),
              fit: BoxFit.cover,
            ),
          ),
        ),
        // Dark gradient overlay for readability
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [
                const Color(0xFF0A1F14).withOpacity(0.7),
                const Color(0xFF1A3D2B).withOpacity(0.5),
                const Color(0xFF2D6A4F).withOpacity(0.6),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),

        // ─── MIDDLE: Drifting golden clouds/mist ───
        AnimatedBuilder(
          animation: _cloudCtrl,
          builder: (_, __) => CustomPaint(
            size: size,
            painter: _CloudPainter(progress: _cloudCtrl.value),
          ),
        ),

        // ─── FOREGROUND: Static tropical leaves frame ───
        Positioned(top: 0, left: 0, right: 0, child: CustomPaint(size: Size(size.width, 200), painter: _LeavesPainter(top: true))),
        Positioned(bottom: 0, left: 0, right: 0, child: CustomPaint(size: Size(size.width, 180), painter: _LeavesPainter(top: false))),

        // ─── BUBBLES: Floating golden particles ───
        AnimatedBuilder(
          animation: _bubbleCtrl,
          builder: (_, __) => CustomPaint(
            size: size,
            painter: _BubblePainter(progress: _bubbleCtrl.value),
          ),
        ),

        // ─── LOGO + TEXT (centered, fades in) ───
        Center(
          child: FadeTransition(
            opacity: _fadeIn,
            child: ScaleTransition(
              scale: _logoScale,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                // Logo
                Container(
                  width: 100, height: 100,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF40916C), Color(0xFF2D6A4F)]),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [BoxShadow(color: const Color(0xFF2D6A4F).withOpacity(0.4), blurRadius: 30, offset: const Offset(0, 10))],
                  ),
                  child: const Center(child: Text('JW', style: TextStyle(color: Colors.white, fontSize: 38, fontWeight: FontWeight.w900, letterSpacing: -1))),
                ),
                const SizedBox(height: 24),
                // Brand name
                const Text('Jaba Waba', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                const SizedBox(height: 8),
                Text('Organic Energy', style: TextStyle(color: kGold.withOpacity(0.8), fontSize: 14, fontWeight: FontWeight.w500, letterSpacing: 1.5)),
              ]),
            ),
          ),
        ),

        // ─── BOTTOM: Subtle loading indicator ───
        Positioned(
          bottom: 60, left: 0, right: 0,
          child: FadeTransition(
            opacity: _fadeIn,
            child: Center(
              child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: kGold.withOpacity(0.4))),
            ),
          ),
        ),
      ]),
    );
  }
}

// ═══ CLOUD PAINTER — drifting golden mist ═══
class _CloudPainter extends CustomPainter {
  final double progress;
  _CloudPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;

    // Multiple cloud layers at different speeds
    for (int i = 0; i < 4; i++) {
      final speed = 0.3 + i * 0.2;
      final offset = ((progress * speed) % 1.0) * size.width * 2 - size.width * 0.5;
      final y = size.height * (0.25 + i * 0.12);
      final opacity = 0.03 + i * 0.015;

      paint.color = const Color(0xFFD4A574).withOpacity(opacity);

      final path = Path();
      path.moveTo(offset - 200, y);
      path.quadraticBezierTo(offset - 100, y - 40 - i * 10, offset, y - 10);
      path.quadraticBezierTo(offset + 80, y + 20, offset + 180, y);
      path.quadraticBezierTo(offset + 250, y - 30, offset + 350, y + 10);
      path.lineTo(offset + 350, y + 60);
      path.lineTo(offset - 200, y + 60);
      path.close();
      canvas.drawPath(path, paint);
    }

    // Horizon glow
    paint.shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Colors.transparent, const Color(0xFFD4A574).withOpacity(0.08), Colors.transparent],
    ).createShader(Rect.fromLTWH(0, size.height * 0.4, size.width, size.height * 0.3));
    canvas.drawRect(Rect.fromLTWH(0, size.height * 0.4, size.width, size.height * 0.3), paint);
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.progress != progress;
}

// ═══ BUBBLE PAINTER — floating golden particles ═══
class _BubblePainter extends CustomPainter {
  final double progress;
  _BubblePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rng = Random(42); // Fixed seed for consistent positions
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < 20; i++) {
      final baseX = rng.nextDouble() * size.width;
      final speed = 0.3 + rng.nextDouble() * 0.7;
      final baseY = size.height - ((progress * speed + i * 0.05) % 1.0) * size.height * 1.2;
      final radius = 1.5 + rng.nextDouble() * 2.5;
      final opacity = 0.1 + rng.nextDouble() * 0.25;

      // Slight horizontal wobble
      final wobble = sin((progress * 6 + i) * pi * 2) * 8;

      paint.color = const Color(0xFFD4A574).withOpacity(opacity);
      canvas.drawCircle(Offset(baseX + wobble, baseY), radius, paint);
    }
  }

  @override
  bool shouldRepaint(_BubblePainter old) => old.progress != progress;
}

// ═══ LEAVES PAINTER — static tropical leaf silhouettes ═══
class _LeavesPainter extends CustomPainter {
  final bool top;
  _LeavesPainter({required this.top});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0D2818).withOpacity(0.7)
      ..style = PaintingStyle.fill;

    if (top) {
      // Top leaves drooping down from corners
      _drawLeaf(canvas, paint, Offset(-20, -10), 120, 0.4);
      _drawLeaf(canvas, paint, Offset(size.width + 20, -10), -120, 0.4);
      _drawLeaf(canvas, paint, Offset(40, -30), 80, 0.3);
      _drawLeaf(canvas, paint, Offset(size.width - 40, -30), -80, 0.3);
    } else {
      // Bottom leaves growing upward from corners
      _drawLeaf(canvas, paint, Offset(-10, size.height + 10), 100, -0.3);
      _drawLeaf(canvas, paint, Offset(size.width + 10, size.height + 10), -100, -0.3);
      _drawLeaf(canvas, paint, Offset(60, size.height + 20), 70, -0.25);
      _drawLeaf(canvas, paint, Offset(size.width - 60, size.height + 20), -70, -0.25);
    }
  }

  void _drawLeaf(Canvas canvas, Paint paint, Offset start, double length, double curve) {
    final path = Path();
    path.moveTo(start.dx, start.dy);
    path.quadraticBezierTo(
      start.dx + length * 0.5, start.dy + length * curve,
      start.dx + length * 0.8, start.dy + length * curve * 1.5,
    );
    path.quadraticBezierTo(
      start.dx + length * 0.5, start.dy + length * curve * 0.8,
      start.dx, start.dy,
    );
    canvas.drawPath(path, paint);

    // Second leaf slightly offset
    final path2 = Path();
    path2.moveTo(start.dx + 15, start.dy + 10);
    path2.quadraticBezierTo(
      start.dx + 15 + length * 0.4, start.dy + 10 + length * curve * 0.8,
      start.dx + 15 + length * 0.6, start.dy + 10 + length * curve * 1.2,
    );
    path2.quadraticBezierTo(
      start.dx + 15 + length * 0.3, start.dy + 10 + length * curve * 0.5,
      start.dx + 15, start.dy + 10,
    );
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
