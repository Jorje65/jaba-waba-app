import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme.dart';

class SpinWheelScreen extends StatefulWidget {
  const SpinWheelScreen({super.key});
  @override
  State<SpinWheelScreen> createState() => _SpinWheelScreenState();
}

class _SpinWheelScreenState extends State<SpinWheelScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;
  bool _spinning = false;
  bool _spunToday = false;
  int? _winIndex;

  static const _segments = [
    _Seg('Free Delivery', Color(0xFF2D6A4F), Icons.local_shipping),
    _Seg('10% Off', Color(0xFFE8A838), Icons.sell),
    _Seg('5 Points', Color(0xFF6B2D5B), Icons.star),
    _Seg('20% Off', Color(0xFFFF6B35), Icons.whatshot),
    _Seg('Try Again', Color(0xFF8E8E93), Icons.refresh),
    _Seg('Free Fizzy Upgrade', Color(0xFF0077B6), Icons.auto_awesome),
    _Seg('15 Points', Color(0xFFC44D7B), Icons.diamond),
    _Seg('KES 100 Off', Color(0xFF34C759), Icons.savings),
  ];

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4));
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCirc);
    _checkSpun();
  }

  Future<void> _checkSpun() async {
    final prefs = await SharedPreferences.getInstance();
    final last = prefs.getString('spin_date') ?? '';
    setState(() => _spunToday = last == DateTime.now().toIso8601String().substring(0, 10));
  }

  void _spin() {
    if (_spinning || _spunToday) return;
    HapticFeedback.heavyImpact();
    final rng = Random();
    final target = rng.nextInt(_segments.length);
    // Spin 5-8 full rotations + land on target segment
    final rotations = 5 + rng.nextInt(3);
    final segAngle = 1.0 / _segments.length;
    final endValue = rotations + (target * segAngle) + (segAngle * 0.5);

    _ctrl.reset();
    _anim = Tween<double>(begin: 0, end: endValue).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    setState(() { _spinning = true; _winIndex = null; });
    _ctrl.forward().then((_) async {
      HapticFeedback.heavyImpact();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('spin_date', DateTime.now().toIso8601String().substring(0, 10));
      final pts = prefs.getInt('game_points') ?? 0;
      if (target == 2) await prefs.setInt('game_points', pts + 5);
      if (target == 6) await prefs.setInt('game_points', pts + 15);
      setState(() { _spinning = false; _spunToday = true; _winIndex = target; });
    });
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(backgroundColor: Colors.transparent, foregroundColor: kWhite, title: const Text('Daily Spin')),
      body: Column(children: [
        const SizedBox(height: 20),
        const Text('Spin to Win!', style: TextStyle(color: kWhite, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text(_spunToday ? 'Come back tomorrow!' : 'Tap the wheel to spin', style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
        const SizedBox(height: 30),
        // Wheel
        Center(child: SizedBox(height: 320, width: 320, child: Stack(alignment: Alignment.center, children: [
          // Spinning wheel
          AnimatedBuilder(animation: _anim, builder: (_, __) => Transform.rotate(
            angle: _anim.value * 2 * pi,
            child: CustomPaint(size: const Size(300, 300), painter: _WheelPainter(_segments)),
          )),
          // Center button
          GestureDetector(
            onTap: _spin,
            child: Container(width: 60, height: 60, decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 12)]),
              child: Center(child: Text(_spinning ? '...' : 'SPIN', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, color: Color(0xFF1A1A2E))))),
          ),
          // Pointer at top
          Positioned(top: 0, child: CustomPaint(size: const Size(24, 30), painter: _PointerPainter())),
        ]))),
        const SizedBox(height: 30),
        // Result
        if (_winIndex != null) Container(
          margin: const EdgeInsets.symmetric(horizontal: 32), padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: _segments[_winIndex!].color.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(_segments[_winIndex!].icon, size: 32, color: kWhite),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('You won!', style: TextStyle(color: kWhite, fontSize: 12)),
              Text(_segments[_winIndex!].label, style: const TextStyle(color: kWhite, fontSize: 18, fontWeight: FontWeight.w800)),
            ]),
          ]),
        ),
        const Spacer(),
        if (!_spunToday && !_spinning) Padding(padding: const EdgeInsets.only(bottom: 40),
          child: ElevatedButton(onPressed: _spin, style: ElevatedButton.styleFrom(backgroundColor: kGold, foregroundColor: kDark, padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16)),
            child: const Text('SPIN THE WHEEL', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)))),
      ]),
    );
  }
}

class _Seg {
  final String label;
  final IconData icon;
  final Color color;
  const _Seg(this.label, this.color, this.icon);
}

class _WheelPainter extends CustomPainter {
  final List<_Seg> segments;
  _WheelPainter(this.segments);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final segAngle = 2 * pi / segments.length;

    for (int i = 0; i < segments.length; i++) {
      final paint = Paint()..color = segments[i].color..style = PaintingStyle.fill;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi / 2 + i * segAngle, segAngle, true, paint);
      // Border
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), -pi / 2 + i * segAngle, segAngle, true, Paint()..color = Colors.white.withOpacity(0.3)..style = PaintingStyle.stroke..strokeWidth = 2);
      // Label text
      final textAngle = -pi / 2 + i * segAngle + segAngle / 2;
      final textRadius = radius * 0.65;
      final textX = center.dx + textRadius * cos(textAngle);
      final textY = center.dy + textRadius * sin(textAngle);
      final tp = TextPainter(text: TextSpan(text: segments[i].label.split(' ').first, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(textX - tp.width / 2, textY - tp.height / 2));
    }
    // Outer ring
    canvas.drawCircle(center, radius, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 4);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, size.height)
      ..lineTo(0, 0)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(path, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
