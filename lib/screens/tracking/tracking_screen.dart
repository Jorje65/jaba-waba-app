import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../../config/env.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

class TrackingScreen extends StatefulWidget {
  final String orderId;
  const TrackingScreen({super.key, required this.orderId});
  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> with TickerProviderStateMixin {
  Map<String, dynamic>? _trackData;
  Timer? _timer;
  bool _loading = true;
  late AnimationController _pulseController;

  static const _statuses = ['confirmed', 'preparing', 'dispatched', 'on_the_way', 'delivered'];
  static const _labels = {
    'new': 'Order Received',
    'confirmed': 'Confirmed',
    'preparing': 'Preparing Your Jaba Waba',
    'dispatched': 'Dispatched',
    'on_the_way': 'On The Way',
    'delivered': 'Delivered S',
  };
  static const _icons = {
    'new': Icons.receipt_rounded,
    'confirmed': Icons.check_circle_outline_rounded,
    'preparing': Icons.blender_rounded,
    'dispatched': Icons.local_shipping_rounded,
    'on_the_way': Icons.delivery_dining_rounded,
    'delivered': Icons.celebration_rounded,
  };
  static const _descriptions = {
    'confirmed': 'Your order has been confirmed',
    'preparing': 'We\'re blending your juice fresh',
    'dispatched': 'Rider is picking up your order',
    'on_the_way': 'Rider is heading to you',
    'delivered': 'Enjoy your Jaba Waba! x}0',
  };

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat(reverse: true);
    _load();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _load());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await http.get(Uri.parse('${Env.apiBase}/api/track/${widget.orderId}?format=json'));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        if (mounted) setState(() { _trackData = data; _loading = false; });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _currentStatus {
    // Map delivery status and order status to our timeline
    final orderStatus = _trackData?['orderStatus'] ?? 'new';
    final deliveryStatus = _trackData?['deliveryStatus'];
    if (orderStatus == 'delivered' || deliveryStatus == 'DELIVERED') return 'delivered';
    if (deliveryStatus == 'ON_THE_WAY' || deliveryStatus == 'IN_TRANSIT') return 'on_the_way';
    if (orderStatus == 'dispatched' || deliveryStatus == 'DISPATCHED' || deliveryStatus == 'PICKED_UP') return 'dispatched';
    if (orderStatus == 'preparing') return 'preparing';
    if (orderStatus == 'confirmed') return 'confirmed';
    return 'confirmed';
  }

  int get _currentIndex => _statuses.indexOf(_currentStatus).clamp(0, 4);

  bool get _hasRider => _trackData?['riderName'] != null && _trackData!['riderName'].toString().isNotEmpty;
  bool get _isDelivered => _currentStatus == 'delivered';
  bool get _isEnRoute => _currentStatus == 'on_the_way' || _currentStatus == 'dispatched';

  void _openLiveTracking() {
    final riderLat = _trackData?['riderLat'];
    final riderLng = _trackData?['riderLng'];
    final custLat = _trackData?['deliveryLat'] ?? _trackData?['customer']?['lat'];
    final custLng = _trackData?['deliveryLng'] ?? _trackData?['customer']?['lng'];

    if (riderLat != null && riderLng != null && custLat != null && custLng != null) {
      // Open Google Maps with rider as origin, customer as destination  shows live route
      launchUrl(
        Uri.parse('https://www.google.com/maps/dir/?api=1&origin=$riderLat,$riderLng&destination=$custLat,$custLng&travelmode=driving'),
        mode: LaunchMode.externalApplication,
      );
    } else if (custLat != null && custLng != null) {
      // Fallback: just show destination
      launchUrl(
        Uri.parse('https://www.google.com/maps/search/?api=1&query=$custLat,$custLng'),
        mode: LaunchMode.externalApplication,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        title: Text(_trackData?['orderNumber'] ?? 'Tracking Order'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.go('/')),
        actions: [
          if (_isEnRoute)
            IconButton(
              icon: const Icon(Icons.map_rounded, color: kPrimary),
              onPressed: _openLiveTracking,
            ),
        ],
      ),
      body: _loading
          ? const JabaLoader()
          : RefreshIndicator(
              color: kPrimary,
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(20), children: [
                _statusHeroCard(),
                const SizedBox(height: 24),
                _timelineCard(),
                const SizedBox(height: 20),
                if (_hasRider && _isEnRoute) ...[_riderCard(), const SizedBox(height: 20)],
                if (_trackData?['customer'] != null) _deliveryAddressCard(),
                if (_isDelivered) ...[const SizedBox(height: 20), _rateButton()],
                const SizedBox(height: 40),
              ]),
            ),
    );
  }

  Widget _statusHeroCard() {
    final status = _currentStatus;
    final isCompleted = _isDelivered;

    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isCompleted ? [kSuccess, const Color(0xFF2ECC71)] : [kPrimary, kPrimaryLight],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: (isCompleted ? kSuccess : kPrimary).withOpacity(0.3), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(children: [
        // Animated icon
        AnimatedBuilder(
          animation: _pulseController,
          builder: (_, child) => Transform.scale(
            scale: _isEnRoute ? 1.0 + (_pulseController.value * 0.1) : 1.0,
            child: child,
          ),
          child: Container(
            width: 68, height: 68,
            decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite.withOpacity(0.15), shape: BoxShape.circle),
            child: Icon(_icons[status] ?? Icons.receipt_rounded, color: kWhite, size: 34),
          ),
        ),
        const SizedBox(height: 16),
        Text(_labels[status] ?? 'Processing', style: const TextStyle(color: kWhite, fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(_descriptions[status] ?? '', style: TextStyle(color: kWhite.withOpacity(0.8), fontSize: 13)),
        if (_isEnRoute) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
            child: const Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.access_time_rounded, color: kWhite, size: 16),
              SizedBox(width: 8),
              Text('ETA: ~15 min', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 13)),
            ]),
          ),
        ],
      ]),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1);
  }

  Widget _timelineCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.timeline_rounded, color: kPrimary, size: 20),
          SizedBox(width: 10),
          Text('Order Progress', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 20),
        ...List.generate(_statuses.length, (i) => _timelineStep(i)),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 200.ms).slideY(begin: 0.05);
  }

  Widget _timelineStep(int index) {
    final status = _statuses[index];
    final done = index <= _currentIndex;
    final active = index == _currentIndex;
    final isLast = index == _statuses.length - 1;
    final icon = _icons[status] ?? Icons.circle;

    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Timeline indicator
      Column(children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          width: 36, height: 36,
          decoration: BoxDecoration(
            gradient: done ? const LinearGradient(colors: [kPrimary, kPrimaryLight]) : null,
            color: done ? null : kLightGrey,
            shape: BoxShape.circle,
            boxShadow: active ? [BoxShadow(color: kPrimary.withOpacity(0.3), blurRadius: 10)] : null,
          ),
          child: Icon(done ? icon : Icons.circle_outlined, color: done ? kWhite : kGrey, size: 18),
        ),
        if (!isLast)
          AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 2.5, height: 36,
            decoration: BoxDecoration(
              color: done && index < _currentIndex ? kPrimary : kLightGrey,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
      ]),
      const SizedBox(width: 14),
      // Step content
      Expanded(
        child: Padding(
          padding: EdgeInsets.only(top: 6, bottom: isLast ? 0 : 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              _labels[status] ?? status,
              style: TextStyle(
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                color: done ? kDark : kGrey,
                fontSize: active ? 15 : 13,
              ),
            ),
            if (active && _descriptions[status] != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(_descriptions[status]!, style: const TextStyle(color: kGrey, fontSize: 11.5)),
              ),
          ]),
        ),
      ),
      // Checkmark for completed
      if (done && !active)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Icon(Icons.check_rounded, color: kSuccess, size: 16),
        ),
    ]);
  }

  Widget _riderCard() {
    final riderName = _trackData?['riderName'] ?? 'Your Rider';
    final riderPhone = _trackData?['riderPhone'] ?? '';
    final phoneClean = riderPhone.replaceAll('+', '').replaceAll(' ', '');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.delivery_dining_rounded, color: kAccent, size: 20),
          SizedBox(width: 10),
          Text('Your Rider', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kAccent, Color(0xFFFF8F5E)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.person_rounded, color: kWhite, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(riderName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 4),
            Row(children: [
              Container(width: 8, height: 8, decoration: const BoxDecoration(color: kSuccess, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              const Text('En route to you', style: TextStyle(color: kGrey, fontSize: 12)),
            ]),
          ])),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          // Call button
          Expanded(child: GestureDetector(
            onTap: () => launchUrl(Uri.parse('tel:$riderPhone')),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
              ),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.phone_rounded, color: kWhite, size: 18),
                SizedBox(width: 8),
                Text('Call Rider', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 14)),
              ]),
            ),
          )),
          const SizedBox(width: 12),
          // WhatsApp button
          Expanded(child: GestureDetector(
            onTap: () => launchUrl(Uri.parse('https://wa.me/$phoneClean'), mode: LaunchMode.externalApplication),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF25D366).withOpacity(0.3)),
              ),
              child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.chat_rounded, color: Color(0xFF25D366), size: 18),
                SizedBox(width: 8),
                Text('WhatsApp', style: TextStyle(color: Color(0xFF25D366), fontWeight: FontWeight.w700, fontSize: 14)),
              ]),
            ),
          )),
        ]),
        const SizedBox(height: 12),
        // Track Live button  opens Google Maps
        GestureDetector(
          onTap: _openLiveTracking,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kAccent, Color(0xFFFF8F5E)]),
              borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: kAccent.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.location_on_rounded, color: kWhite, size: 20),
              SizedBox(width: 8),
              Text('Track Live on Map', style: TextStyle(color: kWhite, fontWeight: FontWeight.w800, fontSize: 15)),
            ]),
          ),
        ),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 300.ms).slideY(begin: 0.05);
  }

  Widget _deliveryAddressCard() {
    final customer = _trackData?['customer'];
    final address = customer?['address'] ?? 'Delivery address';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), borderRadius: BorderRadius.circular(13)),
          child: const Icon(Icons.location_on_rounded, color: kPrimary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Delivery Address', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kGrey)),
          const SizedBox(height: 4),
          Text(address, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
        ])),
      ]),
    ).animate().fadeIn(duration: 400.ms, delay: 400.ms);
  }

  Widget _rateButton() => SizedBox(
    width: double.infinity,
    height: 54,
    child: ElevatedButton.icon(
      onPressed: () => context.push('/rate/${widget.orderId}'),
      icon: const Icon(Icons.star_rounded),
      label: const Text('Rate Your Delivery'),
      style: ElevatedButton.styleFrom(
        backgroundColor: kGold,
        foregroundColor: kDark,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
  ).animate().fadeIn(duration: 400.ms, delay: 500.ms).slideY(begin: 0.1);
}




