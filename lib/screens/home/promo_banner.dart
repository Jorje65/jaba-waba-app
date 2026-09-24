import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../theme.dart';

class PromoBanner extends StatefulWidget {
  const PromoBanner({super.key});
  @override
  State<PromoBanner> createState() => _PromoBannerState();
}

class _PromoBannerState extends State<PromoBanner> {
  final _controller = PageController(viewportFraction: 0.92);
  int _current = 0;
  Timer? _timer;

  static const _promos = [
    _Promo(
      title: 'Free Delivery',
      subtitle: 'On all orders above KES 3,000\nFresh juice, delivered free!',
      cta: 'Order Now',
      route: '/shop',
      gradient: [Color(0xFF2D6A4F), Color(0xFF40916C)],
      emoji: 'delivery',
      accent: Color(0xFF69F0AE),
      badge: 'FREE',
    ),
    _Promo(
      title: 'Buy 3 Get 1 Free',
      subtitle: 'Every weekend  mix & match\nyour favourite Jaba blends',
      cta: 'Shop Blends',
      route: '/shop',
      gradient: [Color(0xFF7C4DFF), Color(0xFF304FFE)],
      emoji: 'blend',
      accent: Color(0xFFB388FF),
      badge: 'WEEKENDS',
    ),
    _Promo(
      title: 'Refer & Earn\nKES 200 Off',
      subtitle: 'Share the juice love  invite\na friend and both save!}',
      cta: 'Refer Now',
      route: '/referral',
      gradient: [Color(0xFFFF6B35), Color(0xFFD32F2F)],
      emoji: 'refer',
      accent: Color(0xFFFFAB91),
      badge: 'INVITE',
    ),
    _Promo(
      title: 'Fresh Energy,\nBottled for You.',
      subtitle: 'Cold pressed - Freshly bottled\nin Nairobi every morning ',
      cta: 'Shop Now',
      route: '/shop',
      gradient: [Color(0xFF1A1A2E), Color(0xFF16213E)],
      emoji: 'wellness',
      accent: Color(0xFFD4A574),
    ),
    _Promo(
      title: '80% Jaba Power',
      subtitle: 'Triple distilled. Our most\nintense blend yet',
      cta: 'Try It',
      route: '/shop',
      gradient: [Color(0xFF1A1A1A), Color(0xFF4A148C)],
      emoji: 'power',
      accent: Color(0xFFFFD700),
      badge: 'PREMIUM',
    ),
    _Promo(
      title: 'Return, Recycle,\nReward.',
      subtitle: 'Hand bottles to rider  earn\ndiscounts saving the planet xR',
      cta: 'Learn More',
      route: '/profile',
      gradient: [Color(0xFF1B5E20), Color(0xFF004D40)],
      emoji: 'fresh',
      accent: Color(0xFF69F0AE),
      badge: 'ECO',
    ),
    _Promo(
      title: 'Live Rider\nTracking',
      subtitle: 'Watch your rider in real-time\non an interactive map',
      cta: 'Place Order',
      route: '/shop',
      gradient: [Color(0xFF1A237E), Color(0xFF0D47A1)],
      emoji: 'hydrate',
      accent: Color(0xFF82B1FF),
      badge: 'LIVE',
    ),
    _Promo(
      title: 'Citrus Gold',
      subtitle: 'Orange - Pixies - Pineapple\nBursting with sunshine ',
      cta: 'Order Now',
      route: '/shop',
      gradient: [Color(0xFFFF8F00), Color(0xFFE65100)],
      emoji: 'sunrise',
      accent: Color(0xFFFFE082),
      badge: 'NEW',
    ),
    _Promo(
      title: 'Spin & Win!',
      subtitle: 'Free delivery, discounts\n& surprise rewards}',
      cta: 'Play Now',
      route: '/rewards',
      gradient: [Color(0xFF7C4DFF), Color(0xFF304FFE)],
      emoji: 'detox',
      accent: Color(0xFFB388FF),
    ),
    _Promo(
      title: 'Join the Club',
      subtitle: 'Members get 20% off,\nearly access & loyalty points',
      cta: 'Join Free',
      route: '/profile',
      gradient: [Color(0xFFFF6B35), Color(0xFFD32F2F)],
      emoji: 'bundle',
      accent: Color(0xFFFFAB91),
      badge: 'VIP',
    ),
    _Promo(
      title: 'Hydration Goals',
      subtitle: 'Track intake, earn points,\nstay energized all day',
      cta: 'Start',
      route: '/wellness',
      gradient: [Color(0xFF00897B), Color(0xFF004D40)],
      emoji: 'energy',
      accent: Color(0xFF80CBC4),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = (_current + 1) % _promos.length;
      _controller.animateToPage(next, duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      SizedBox(
        height: 200,
        child: PageView.builder(
          controller: _controller,
          onPageChanged: (i) => setState(() => _current = i),
          itemCount: _promos.length,
          itemBuilder: (ctx, i) => _PromoCard(promo: _promos[i], active: i == _current),
        ),
      ),
      const SizedBox(height: 14),
      SmoothPageIndicator(
        controller: _controller,
        count: _promos.length,
        effect: ExpandingDotsEffect(
          dotHeight: 6,
          dotWidth: 6,
          expansionFactor: 4,
          spacing: 5,
          activeDotColor: _promos[_current].accent,
          dotColor: kGrey.withOpacity(0.2),
        ),
      ),
    ]).animate().fadeIn(duration: 600.ms);
  }
}

class _PromoCard extends StatelessWidget {
  final _Promo promo;
  final bool active;
  const _PromoCard({required this.promo, required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: active ? 1.0 : 0.94,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
      child: GestureDetector(
        onTap: () => context.push(promo.route),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: promo.gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: promo.gradient[0].withOpacity(active ? 0.45 : 0.15), blurRadius: active ? 24 : 10, offset: const Offset(0, 10))],
          ),
          child: Stack(children: [
            // Decorative circles
            Positioned(right: -20, top: -20, child: Container(width: 100, height: 100, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.06)))),
            Positioned(left: -25, bottom: -25, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.04)))),
            Positioned(right: 50, bottom: -30, child: Container(width: 60, height: 60, decoration: BoxDecoration(shape: BoxShape.circle, color: promo.accent.withOpacity(0.08)))),

            // Badge
            if (promo.badge != null)
              Positioned(top: 14, right: 14, child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: promo.accent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: [BoxShadow(color: promo.accent.withOpacity(0.4), blurRadius: 8)],
                ),
                child: Text(promo.badge!, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
              )),

            // Content
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(promo.title, style: const TextStyle(color: kWhite, fontSize: 19, fontWeight: FontWeight.w900, height: 1.15, letterSpacing: -0.3)),
                  const SizedBox(height: 8),
                  Text(promo.subtitle, style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 11.5, height: 1.4)),
                  const SizedBox(height: 14),
                  // CTA button
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: promo.accent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: promo.accent.withOpacity(0.3), width: 1),
                    ),
                    child: Text(promo.cta, style: const TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ])),
                const SizedBox(width: 8),
                AnimatedScale(
                  scale: active ? 1.0 : 0.8,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.elasticOut,
                  child: Icon(_emojiIcon(promo.emoji), size: 50, color: promo.accent),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

IconData _emojiIcon(String key) {
  switch (key) {
    case 'delivery': return Icons.local_shipping_rounded;
    case 'blend': return Icons.blender_rounded;
    case 'refer': return Icons.people_rounded;
    case 'wellness': return Icons.spa_rounded;
    case 'power': return Icons.bolt_rounded;
    case 'fresh': return Icons.eco_rounded;
    case 'hydrate': return Icons.water_drop_rounded;
    case 'sunrise': return Icons.wb_sunny_rounded;
    case 'detox': return Icons.healing_rounded;
    case 'bundle': return Icons.shopping_basket_rounded;
    case 'energy': return Icons.flash_on_rounded;
    default: return Icons.local_drink_rounded;
  }
}

class _Promo {
  final String title, subtitle, cta, route, emoji;
  final String? badge;
  final List<Color> gradient;
  final Color accent;
  const _Promo({required this.title, required this.subtitle, required this.cta, required this.route, required this.gradient, required this.emoji, required this.accent, this.badge});
}



