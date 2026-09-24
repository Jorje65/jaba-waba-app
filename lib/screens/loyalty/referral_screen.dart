import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});
  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> with SingleTickerProviderStateMixin {
  String _code = '';
  int _referralCount = 0;
  bool _loading = true;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
    _loadReferralCode();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
  }

  Future<void> _loadReferralCode() async {
    final prefs = await SharedPreferences.getInstance();
    String? code = prefs.getString('referral_code');

    if (code == null || code.isEmpty) {
      // Generate from first 4 chars of phone + random 2 digits
      String phone = '';
      try {
        final user = FirebaseAuth.instance.currentUser;
        phone = user?.phoneNumber ?? '';
      } catch (_) {}

      if (phone.isEmpty) {
        phone = prefs.getString('customer_phone') ?? '0700';
      }

      // Take last 4 digits of phone + 2 random digits
      final phoneDigits = phone.replaceAll(RegExp(r'[^0-9]'), '');
      final last4 = phoneDigits.length >= 4 ? phoneDigits.substring(phoneDigits.length - 4) : phoneDigits.padLeft(4, '0');
      final random2 = (Random().nextInt(90) + 10).toString();
      code = 'JW$last4$random2';
      await prefs.setString('referral_code', code);
    }

    _referralCount = prefs.getInt('referral_count') ?? 0;
    setState(() { _code = code!; _loading = false; });
  }

  String get _link => 'https://jaba-waba.vercel.app/r/$_code';

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: _code));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Row(children: [
        Icon(Icons.check_circle_rounded, color: kWhite, size: 18),
        SizedBox(width: 10),
        Text('Code copied to clipboard!'),
      ]),
      backgroundColor: kPrimary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  void _shareWhatsApp() {
    final msg = 'Hey! Try Jaba Waba juice delivery x\n\nUse my referral code *$_code* for KES 200 off your first order!\n\nOrder here: $_link';
    launchUrl(Uri.parse('https://wa.me/?text=${Uri.encodeComponent(msg)}'), mode: LaunchMode.externalApplication);
  }

  void _shareSMS() {
    final msg = 'Try Jaba Waba! Use code $_code for KES 200 off. Order: $_link';
    launchUrl(Uri.parse('sms:?body=${Uri.encodeComponent(msg)}'));
  }

  void _shareGeneral() {
    final msg = 'Try Jaba Waba juice delivery! Use my code $_code for KES 200 off your first order. $_link';
    Clipboard.setData(ClipboardData(text: msg));
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Referral message copied  paste it anywhere!'),
      backgroundColor: kPrimary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(title: const Text('Refer & Earn'), leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop())),
        body: const JabaLoader(),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Refer & Earn'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
      ),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        // Hero card
        _heroCard(),
        const SizedBox(height: 24),
        // Referral code card
        _codeCard(),
        const SizedBox(height: 20),
        // Share options
        _shareCard(),
        const SizedBox(height: 20),
        // Stats card
        _statsCard(),
        const SizedBox(height: 24),
        // How it works
        _howItWorksCard(),
        const SizedBox(height: 40),
      ]),
    );
  }

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight], begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Stack(children: [
        Positioned(right: -15, top: -15, child: Container(width: 80, height: 80, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.08)))),
        Positioned(left: -20, bottom: -20, child: Container(width: 60, height: 60, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.05)))),
        Column(children: [
          const Text('x}', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 14),
          const Text('Give KES 200, Get KES 200', style: TextStyle(color: kWhite, fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.3)),
          const SizedBox(height: 10),
          Text(
            'Share your code with friends. They get KES 200 off\ntheir first order, you earn KES 200 in credits!',
            style: TextStyle(color: kWhite.withOpacity(0.85), fontSize: 13, height: 1.5),
            textAlign: TextAlign.center,
          ),
        ]),
      ]),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.08);
  }

  Widget _codeCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Your Referral Code', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: kGrey)),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            color: kPrimary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kPrimary.withOpacity(0.15), width: 1.5),
          ),
          child: Row(children: [
            Expanded(child: Text(_code, style: const TextStyle(
              fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 3, color: kPrimary,
            ))),
            GestureDetector(
              onTap: _copyCode,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kPrimary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.copy_rounded, color: kPrimary, size: 20),
              ),
            ),
          ]),
        ),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms).slideY(begin: 0.05);
  }

  Widget _shareCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Share with Friends', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: kGrey)),
        const SizedBox(height: 16),
        Row(children: [
          _shareButton(
            icon: Icons.chat_rounded,
            label: 'WhatsApp',
            color: const Color(0xFF25D366),
            onTap: _shareWhatsApp,
          ),
          const SizedBox(width: 12),
          _shareButton(
            icon: Icons.sms_rounded,
            label: 'SMS',
            color: const Color(0xFF5B7FFF),
            onTap: _shareSMS,
          ),
          const SizedBox(width: 12),
          _shareButton(
            icon: Icons.share_rounded,
            label: 'More',
            color: kAccent,
            onTap: _shareGeneral,
          ),
        ]),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 300.ms).slideY(begin: 0.05);
  }

  Widget _shareButton({required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    return Expanded(child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      ),
    ));
  }

  Widget _statsCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Row(children: [
        _statItem(icon: Icons.people_rounded, value: '$_referralCount', label: 'Friends Referred', color: kPrimary),
        Container(width: 1, height: 40, color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF2A2A3A) : kLightGrey),
        _statItem(icon: Icons.monetization_on_rounded, value: 'KES ${_referralCount * 200}', label: 'Earned', color: kGold),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms).slideY(begin: 0.05);
  }

  Widget _statItem({required IconData icon, required String value, required String label, required Color color}) {
    return Expanded(child: Column(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
        child: Icon(icon, color: color, size: 22),
      ),
      const SizedBox(height: 10),
      Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
      const SizedBox(height: 4),
      Text(label, style: const TextStyle(color: kGrey, fontSize: 11)),
    ]));
  }

  Widget _howItWorksCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 14, offset: const Offset(0, 6))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.lightbulb_rounded, color: kGold, size: 20),
          SizedBox(width: 10),
          Text('How It Works', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 18),
        _step(1, 'Share your code', 'Send your unique code to friends via WhatsApp, SMS, or any app', Icons.share_rounded, kPrimary),
        _step(2, 'Friend places order', 'They enter your code at checkout for KES 200 off', Icons.shopping_bag_rounded, kAccent),
        _step(3, 'You both save', 'You earn KES 200 credit on your next order!', Icons.celebration_rounded, kGold),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 500.ms).slideY(begin: 0.05);
  }

  Widget _step(int num, String title, String subtitle, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color, color.withOpacity(0.7)]),
            shape: BoxShape.circle,
          ),
          child: Center(child: Text('$num', style: const TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 14))),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: kGrey, fontSize: 12, height: 1.4)),
        ])),
      ]),
    );
  }
}




