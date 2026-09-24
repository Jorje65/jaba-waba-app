import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import '../../services/api.dart';
import '../../services/cart_service.dart';
import '../../services/auth_service.dart';
import '../../config/env.dart';
import '../../theme.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _promoCtrl = TextEditingController();
  bool _placing = false;
  String? _phoneError;
  String? _addressError;
  List<dynamic> _suggestions = [];
  double? _lat, _lng;
  bool _addressConfirmed = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) {
      // Redirect to login if not authenticated
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to place an order'), backgroundColor: kWarning));
          context.go('/login');
        }
      });
      return;
    }
    _phoneCtrl.text = auth.user?.phoneNumber?.replaceAll('+254', '0') ?? '';
    _nameCtrl.text = auth.user?.displayName ?? '';
  }

  Timer? _debounce;

  Future<void> _searchPlaces(String query) async {
    // User is typing - invalidate previous selection
    _addressConfirmed = false;
    _lat = null;
    _lng = null;
    if (query.length < 3) { setState(() => _suggestions = []); return; }

    // Debounce: wait 300ms after user stops typing
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final res = await http.get(Uri.parse('${Env.apiBase}/api/places/search?input=${Uri.encodeComponent(query)}'));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final predictions = (data['predictions'] as List? ?? []).map((p) => {
            'placeId': p['place_id'],
            'description': p['description'],
            'mainText': p['structured_formatting']?['main_text'] ?? p['description'],
            'secondaryText': p['structured_formatting']?['secondary_text'],
          }).toList();
          if (mounted && _addressCtrl.text == query) setState(() => _suggestions = predictions);
        }
      } catch (_) {}
    });
  }

  Future<void> _selectPlace(dynamic place) async {
    final desc = place['description'] ?? place['mainText'] ?? '';
    _addressCtrl.text = desc;
    setState(() => _suggestions = []);

    // Get coordinates from Place Details
    try {
      final placeId = place['placeId'];
      final res = await http.get(Uri.parse('${Env.apiBase}/api/places/details?placeId=$placeId'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['lat'] != null && data['lng'] != null) {
          _lat = (data['lat'] as num).toDouble();
          _lng = (data['lng'] as num).toDouble();
          _addressConfirmed = true;
          if (data['address'] != null) _addressCtrl.text = data['address'];
        } else {
          // Fallback: try result.geometry.location format
          final loc = data['result']?['geometry']?['location'];
          if (loc != null) {
            _lat = (loc['lat'] as num).toDouble();
            _lng = (loc['lng'] as num).toDouble();
            _addressConfirmed = true;
            final addr = data['result']?['formatted_address'];
            if (addr != null) _addressCtrl.text = addr;
          }
        }
      }
    } catch (_) {}
    setState(() => _addressError = null);
  }

  // Fallback: let user confirm address manually if Places search isn't finding it
  void _useManualAddress() {
    if (_addressCtrl.text.trim().length < 5) return;
    // Default to Nairobi CBD coordinates  delivery will be zone-matched on backend
    _lat = -1.2864;
    _lng = 36.7834;
    _addressConfirmed = true;
    setState(() => _addressError = null);
  }

  Future<void> _applyPromo() async {
    final code = _promoCtrl.text.trim();
    if (code.isEmpty) return;
    try {
      final cart = context.read<CartService>();
      final result = await context.read<ApiService>().validateDiscount(code, cart.subtotal);
      if (result['valid'] == true) {
        final discount = (result['discount'] as num?)?.toDouble() ?? 0;
        cart.applyDiscount(code, discount);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('S $code applied  KES ${discount.toInt()} off!'), backgroundColor: kSuccess));
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid promo code'), backgroundColor: kError));
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not validate code'), backgroundColor: kError));
    }
    if (mounted) setState(() {});
  }

  Future<void> _placeOrder() async {
    // Validate name
    if (_nameCtrl.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter your full name'), backgroundColor: kError));
      return;
    }

    // Validate phone - strict Kenyan format
    final phone = _phoneCtrl.text.trim();
    if (!RegExp(r'^0[17]\d{8}$').hasMatch(phone)) {
      setState(() => _phoneError = 'Enter valid Kenyan number: 07XX or 01XX (10 digits)');
      return;
    }
    setState(() => _phoneError = null);

    // Validate address - must be selected from Google Places
    if (!_addressConfirmed || _lat == null || _lng == null) {
      setState(() => _addressError = 'Select a location from the dropdown suggestions');
      return;
    }

    setState(() => _placing = true);
    try {
      final cart = context.read<CartService>();
      final phone = _phoneCtrl.text.trim();
      final amount = cart.total;

      // Generate persistent device fingerprint
      final devicePrefs = await SharedPreferences.getInstance();
      String? deviceId = devicePrefs.getString('device_id');
      if (deviceId == null) {
        deviceId = 'DEV-${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}';
        await devicePrefs.setString('device_id', deviceId);
      }

      final result = await context.read<ApiService>().placeOrder({
        'customer': {'name': _nameCtrl.text.trim(), 'phone': '+254${phone.substring(1)}'},
        'items': cart.toJson(),
        'deliveryAddress': _addressCtrl.text,
        'deliveryLat': _lat,
        'deliveryLng': _lng,
        'notes': _notesCtrl.text,
        'deviceId': deviceId,
      });
      final orderId = result['id'] ?? result['orderNumber'] ?? '';

      if (orderId.toString().isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order creation failed'), backgroundColor: kError));
        setState(() => _placing = false);
        return;
      }

      // Save order and navigate to tracking
      final prefs = await SharedPreferences.getInstance();
      final orders = prefs.getStringList('my_orders') ?? [];
      orders.insert(0, orderId);
      await prefs.setStringList('my_orders', orders);
      cart.clear();

      // Attempt M-Pesa STK Push (non-blocking  order is already placed)
      try {
        final stkRes = await http.post(
          Uri.parse('${Env.apiBase}/api/mpesa/stk-push'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': '+254${phone.substring(1)}', 'amount': amount, 'orderId': orderId}),
        );
        if (stkRes.statusCode == 200) {
          // STK sent  customer will get M-Pesa prompt
        }
      } catch (_) {}

      if (mounted) context.go('/tracking/$orderId');
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: kError));
    }
    if (mounted) setState(() => _placing = false);
  }

  Future<bool> _showPaymentWaiting(String orderId) async {
    return await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PaymentWaitingDialog(orderId: orderId),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartService>();
    final fmt = NumberFormat('#,##0', 'en');

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Checkout'), leading: BackButton(onPressed: () => context.pop())),
      body: SingleChildScrollView(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Delivery Details', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 14),

        // Name
        TextField(controller: _nameCtrl, textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Full Name', prefixIcon: Icon(Icons.person_outline_rounded, size: 20))),
        const SizedBox(height: 12),

        // Phone - STRICT: digits only, max 10, must start with 0
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.number,
          maxLength: 10,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          decoration: InputDecoration(
            hintText: '0712345678',
            counterText: '',
            prefixIcon: const Padding(padding: EdgeInsets.only(left: 14, right: 8),
              child: Row(mainAxisSize: MainAxisSize.min, children: [Text('x!x! +254', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600))])),
            errorText: _phoneError,
          ),
        ),
        const SizedBox(height: 12),

        // Address - Google Places ONLY
        TextField(
          controller: _addressCtrl,
          onChanged: _searchPlaces,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Theme.of(context).brightness == Brightness.dark ? kWhite : kDark),
          decoration: InputDecoration(
            hintText: 'Search delivery location...',
            hintStyle: TextStyle(color: kGrey.withOpacity(0.6)),
            prefixIcon: const Icon(Icons.location_on_outlined, size: 20, color: kPrimary),
            errorText: _addressError,
            filled: true,
            fillColor: Theme.of(context).brightness == Brightness.dark ? kDarkSoft : kLightGrey,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
            suffixIcon: _addressConfirmed
                ? const Padding(padding: EdgeInsets.all(12), child: Icon(Icons.check_circle, color: kSuccess, size: 22))
                : null,
          ),
        ),
        // Place suggestions
        if (_suggestions.isNotEmpty) Container(
          constraints: const BoxConstraints(maxHeight: 200),
          margin: const EdgeInsets.only(top: 4, bottom: 8),
          decoration: BoxDecoration(color: Theme.of(context).cardTheme.color ?? kWhite, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: kLightGrey),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8)]),
          child: ListView(shrinkWrap: true, children: _suggestions.take(5).map((s) => ListTile(
            dense: true,
            leading: const Icon(Icons.place_rounded, size: 18, color: kPrimary),
            title: Text(s['mainText'] ?? s['description'] ?? '', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            subtitle: s['secondaryText'] != null
                ? Text(s['secondaryText'], style: const TextStyle(fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis)
                : null,
            onTap: () => _selectPlace(s),
          )).toList()),
        ),
        if (!_addressConfirmed && _addressCtrl.text.length >= 5 && _suggestions.isEmpty)
          Padding(padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Row(children: [
              Expanded(child: Text('Can\'t find your location?', style: TextStyle(color: kGrey, fontSize: 11))),
              TextButton.icon(
                onPressed: _useManualAddress,
                icon: const Icon(Icons.check_circle_outline, size: 16),
                label: const Text('Use this address', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(foregroundColor: kPrimary, padding: const EdgeInsets.symmetric(horizontal: 8)),
              ),
            ]),
          ),

        const SizedBox(height: 12),
        TextField(controller: _notesCtrl, decoration: const InputDecoration(hintText: 'Delivery notes (optional)', prefixIcon: Icon(Icons.note_outlined, size: 20))),
        const SizedBox(height: 24),

        const Text('Order Summary', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 10),
        ...cart.items.map((i) => Padding(padding: const EdgeInsets.only(bottom: 8),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Expanded(child: Text('${i.qty}x ${i.name} (${i.size})', style: const TextStyle(fontSize: 13))),
            Text('KES ${fmt.format(i.price * i.qty)}', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          ]))),
        const Divider(height: 24),
        // Promo code
        Row(children: [
          Expanded(child: TextField(
            controller: _promoCtrl,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            decoration: InputDecoration(
              hintText: 'Promo code',
              hintStyle: TextStyle(color: kGrey.withOpacity(0.5)),
              prefixIcon: const Icon(Icons.local_offer_rounded, size: 18, color: kPrimary),
              filled: true, fillColor: kLightGrey,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          )),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: _applyPromo,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(color: kPrimary, borderRadius: BorderRadius.circular(12)),
              child: const Text('Apply', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700, fontSize: 13)),
            ),
          ),
        ]),
        if (cart.discountCode != null) Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            const Icon(Icons.check_circle, color: kSuccess, size: 16),
            const SizedBox(width: 6),
            Text('${cart.discountCode} applied  KES ${cart.discountAmount.toInt()} off', style: const TextStyle(color: kSuccess, fontSize: 12, fontWeight: FontWeight.w600)),
            const Spacer(),
            GestureDetector(onTap: () => setState(() => cart.applyDiscount('', 0)), child: const Icon(Icons.close, size: 16, color: kGrey)),
          ]),
        ),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Total', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          Text('KES ${fmt.format(cart.total)}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: kPrimary)),
        ]),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _placing ? null : _placeOrder,
          child: _placing
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kWhite))
              : const Text('Place Order'),
        )),
        const SizedBox(height: 40),
      ])),
    );
  }
}



// "" PAYMENT WAITING DIALOG ""
class _PaymentWaitingDialog extends StatefulWidget {
  final String orderId;
  const _PaymentWaitingDialog({required this.orderId});
  @override
  State<_PaymentWaitingDialog> createState() => _PaymentWaitingDialogState();
}

class _PaymentWaitingDialogState extends State<_PaymentWaitingDialog> {
  Timer? _timer;
  int _elapsed = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() { _timer?.cancel(); super.dispose(); }

  Future<void> _poll() async {
    _elapsed += 3;
    if (_elapsed > 90) { _timer?.cancel(); if (mounted) Navigator.pop(context, false); return; }
    try {
      final res = await http.get(Uri.parse('${Env.apiBase}/api/mpesa/status?orderId=${widget.orderId}'));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final status = data['paymentStatus'] ?? 'processing';
        if (status == 'paid') { _timer?.cancel(); if (mounted) Navigator.pop(context, true); }
        else if (status == 'failed') { _timer?.cancel(); if (mounted) Navigator.pop(context, false); }
        else { setState(() => _elapsed = _elapsed); }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12),
        const CircularProgressIndicator(color: kPrimary),
        const SizedBox(height: 20),
        const Text('Check your phone', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        const SizedBox(height: 8),
        const Text('Enter your M-Pesa PIN to\ncomplete payment', textAlign: TextAlign.center, style: TextStyle(color: kGrey, fontSize: 13)),
        const SizedBox(height: 12),
        Text('${_elapsed}s', style: const TextStyle(color: kGrey, fontSize: 12)),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
      ],
    );
  }
}

