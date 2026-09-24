import 'package:flutter/material.dart';
import '../theme.dart';

class JabaLoader extends StatefulWidget {
  const JabaLoader({super.key});
  @override
  State<JabaLoader> createState() => _JabaLoaderState();
}

class _JabaLoaderState extends State<JabaLoader> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      RotationTransition(
        turns: CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
        child: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
          child: const Icon(Icons.local_drink, color: kPrimary, size: 26),
        ),
      ),
      const SizedBox(height: 12),
      Text('Loading...', style: TextStyle(fontSize: 12, color: Colors.grey[400], fontWeight: FontWeight.w500)),
    ]));
  }
}
