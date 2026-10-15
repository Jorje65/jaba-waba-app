import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/env.dart';

class ApiService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  String? _token;
  bool _storageAvailable = true;

  Future<Map<String, String>> get _headers async {
    if (_token == null) {
      try {
        _token = await _storage.read(key: 'token');
      } catch (_) {
        // Fallback to shared_preferences if secure storage fails
        _storageAvailable = false;
        try {
          final prefs = await SharedPreferences.getInstance();
          _token = prefs.getString('auth_token');
        } catch (_) {}
      }
    }
    return {
      'Content-Type': 'application/json',
      if (_token != null) 'Authorization': 'Bearer $_token',
    };
  }

  Future<void> setToken(String token) async {
    _token = token;
    try {
      await _storage.write(key: 'token', value: token);
    } catch (_) {
      _storageAvailable = false;
    }
    // Always write to shared_preferences as backup
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('auth_token', token);
    } catch (_) {}
  }

  Future<void> clearToken() async {
    _token = null;
    try { await _storage.delete(key: 'token'); } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
    } catch (_) {}
  }

  // ─── Products ─────────────────────────────────────────────
  Future<List<dynamic>> getProducts() async {
    final r = await http.get(Uri.parse('${Env.apiBase}/api/products'));
    if (r.statusCode == 200) return jsonDecode(r.body);
    return [];
  }

  // ─── Orders ───────────────────────────────────────────────
  Future<Map<String, dynamic>> placeOrder(Map<String, dynamic> data) async {
    final r = await http.post(
      Uri.parse('${Env.apiBase}/api/orders'),
      headers: await _headers,
      body: jsonEncode(data),
    );
    return jsonDecode(r.body);
  }

  Future<Map<String, dynamic>> getOrder(String id) async {
    final r = await http.get(
      Uri.parse('${Env.apiBase}/api/orders/$id'),
      headers: await _headers,
    );
    return jsonDecode(r.body);
  }

  Future<List<dynamic>> getMyOrders() async {
    try {
      final r = await http.get(
        Uri.parse('${Env.apiBase}/api/orders/mine'),
        headers: await _headers,
      );
      if (r.statusCode == 200) return jsonDecode(r.body);
    } catch (_) {}
    return [];
  }

  // ─── Delivery ─────────────────────────────────────────────
  Future<Map<String, dynamic>> getDeliveryFee(double lat, double lng, double subtotal) async {
    final r = await http.post(
      Uri.parse('${Env.apiBase}/api/delivery/fee'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'lat': lat, 'lng': lng, 'subtotal': subtotal}),
    );
    return jsonDecode(r.body);
  }

  // ─── Feedback & Ratings ───────────────────────────────────
  Future<void> submitFeedback(Map<String, dynamic> data) async {
    try {
      await http.post(
        Uri.parse('${Env.apiBase}/api/feedback'),
        headers: await _headers,
        body: jsonEncode(data),
      );
    } catch (_) {}
  }

  Future<void> submitRating(Map<String, dynamic> data) async {
    try {
      await http.post(
        Uri.parse('${Env.apiBase}/api/ratings'),
        headers: await _headers,
        body: jsonEncode(data),
      );
    } catch (_) {}
  }

  // ─── Wellness Tips ────────────────────────────────────────
  Future<List<dynamic>> getWellnessTips() async {
    try {
      final r = await http.get(Uri.parse('${Env.apiBase}/api/wellness-tips'));
      if (r.statusCode == 200) return jsonDecode(r.body);
    } catch (_) {}
    return [];
  }

  // ─── Notifications ────────────────────────────────────────
  Future<void> registerFcmToken(String token) async {
    try {
      await http.post(
        Uri.parse('${Env.apiBase}/api/notifications/register'),
        headers: await _headers,
        body: jsonEncode({'token': token}),
      );
    } catch (_) {}
  }

  // ─── Discounts ────────────────────────────────────────────
  Future<Map<String, dynamic>> validateDiscount(String code, double subtotal) async {
    try {
      final r = await http.get(Uri.parse('${Env.apiBase}/api/discounts?code=$code'));
      if (r.statusCode == 200) return jsonDecode(r.body);
    } catch (_) {}
    return {'valid': false};
  }

  // ─── Loyalty ──────────────────────────────────────────────
  // Fetches server-computed points + tier so the rewards screen shows real
  // numbers instead of a hardcoded 0.
  Future<Map<String, dynamic>?> getLoyalty({String? customerId, String? phone}) async {
    try {
      // Prefer the RESTful path when we have an id; fall back to the phone-keyed
      // query endpoint when only the Firebase phone is known.
      final uri = customerId != null
          ? '${Env.apiBase}/api/customers/$customerId/loyalty'
          : '${Env.apiBase}/api/loyalty?phone=${Uri.encodeComponent(phone ?? '')}';
      final r = await http.get(Uri.parse(uri), headers: await _headers);
      if (r.statusCode == 200) return jsonDecode(r.body);
    } catch (_) {}
    return null;
  }

  // ─── Signals (behavioral telemetry) ───────────────────────
  // Fire-and-forget emission of a behavioral signal to the backend signal spine.
  // Used for mood check-ins, hydration logs, game engagement, etc. Never throws —
  // telemetry must not disrupt the user experience.
  Future<void> postSignal(String type, Map<String, dynamic> payload, {String? customerId}) async {
    try {
      await http.post(
        Uri.parse('${Env.apiBase}/api/signals'),
        headers: await _headers,
        body: jsonEncode({
          'type': type,
          'payload': payload,
          if (customerId != null) 'customerId': customerId,
          'ts': DateTime.now().toUtc().toIso8601String(),
        }),
      );
    } catch (_) {}
  }
}
