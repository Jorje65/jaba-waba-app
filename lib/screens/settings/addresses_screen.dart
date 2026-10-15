import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../config/env.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

// â”€â”€â”€ Address Model â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class Address {
  final String? id;
  final String customerId;
  final String label;
  final String address;
  final double lat;
  final double lng;
  final bool isDefault;

  Address({this.id, required this.customerId, required this.label, required this.address, required this.lat, required this.lng, this.isDefault = false});

  factory Address.fromJson(Map<String, dynamic> json) => Address(
    id: json['id'],
    customerId: json['customerId'] ?? '',
    label: json['label'] ?? 'Home',
    address: json['address'] ?? '',
    lat: (json['lat'] ?? 0).toDouble(),
    lng: (json['lng'] ?? 0).toDouble(),
    isDefault: json['isDefault'] ?? false,
  );

  Map<String, dynamic> toJson() => {
    'customerId': customerId,
    'label': label,
    'address': address,
    'lat': lat,
    'lng': lng,
    'isDefault': isDefault,
  };
}

// â”€â”€â”€ Addresses Screen â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});
  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> with SingleTickerProviderStateMixin {
  List<Address> _addresses = [];
  bool _loading = true;
  String? _customerId;
  late AnimationController _fabController;

  static const _labelIcons = {
    'Home': Icons.home_rounded,
    'Work': Icons.work_rounded,
    'Gym': Icons.fitness_center_rounded,
    'Other': Icons.place_rounded,
  };

  static const _labelColors = {
    'Home': Color(0xFF4A9B6F),
    'Work': Color(0xFF5B7FFF),
    'Gym': Color(0xFFFF6B35),
    'Other': Color(0xFF8E8E93),
  };

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _loadCustomerId();
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomerId() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _customerId = user.uid;
      } else {
        final prefs = await SharedPreferences.getInstance();
        _customerId = prefs.getString('customer_id');
      }
    } catch (_) {
      final prefs = await SharedPreferences.getInstance();
      _customerId = prefs.getString('customer_id');
    }
    if (_customerId != null) {
      _fetchAddresses();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _fetchAddresses() async {
    setState(() => _loading = true);
    try {
      final r = await http.get(Uri.parse('${Env.apiBase}/api/customers/$_customerId/addresses'));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final list = data is List ? data : (data['addresses'] ?? []);
        setState(() {
          _addresses = list.map<Address>((e) => Address.fromJson(e)).toList();
          _addresses.sort((a, b) => b.isDefault ? 1 : -1);
        });
      }
    } catch (_) {
      // Fallback to local storage
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList('saved_addresses') ?? [];
      setState(() => _addresses = saved.asMap().entries.map((e) => Address(
        id: 'local_${e.key}',
        customerId: _customerId ?? '',
        label: 'Home',
        address: e.value,
        lat: -1.2921,
        lng: 36.8219,
        isDefault: e.key == 0,
      )).toList());
    }
    setState(() => _loading = false);
  }

  Future<void> _setDefault(Address address) async {
    try {
      await http.patch(
        Uri.parse('${Env.apiBase}/api/customers/$_customerId/addresses'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'id': address.id, 'isDefault': true}),
      );
    } catch (_) {}
    setState(() {
      for (var a in _addresses) {
        if (a.id == address.id) {
          _addresses[_addresses.indexOf(a)] = Address(
            id: a.id, customerId: a.customerId, label: a.label,
            address: a.address, lat: a.lat, lng: a.lng, isDefault: true,
          );
        } else if (a.isDefault) {
          _addresses[_addresses.indexOf(a)] = Address(
            id: a.id, customerId: a.customerId, label: a.label,
            address: a.address, lat: a.lat, lng: a.lng, isDefault: false,
          );
        }
      }
      _addresses.sort((a, b) => b.isDefault ? 1 : -1);
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: const Text('Default address updated'), backgroundColor: kSuccess, behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
      );
    }
  }

  Future<void> _deleteAddress(Address address) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Address'),
        content: Text('Remove "${address.label}" from saved addresses?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: kError)),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await http.delete(
        Uri.parse('${Env.apiBase}/api/customers/$_customerId/addresses?id=${address.id}'),
      );
    } catch (_) {}
    setState(() => _addresses.removeWhere((a) => a.id == address.id));
  }

  Future<void> _addOrEditAddress({Address? existing}) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddAddressSheet(
        customerId: _customerId ?? '',
        existing: existing,
      ),
    );
    if (result != null) {
      try {
        final r = await http.post(
          Uri.parse('${Env.apiBase}/api/customers/$_customerId/addresses'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(result.toJson()),
        );
        if (r.statusCode == 200 || r.statusCode == 201) {
          _fetchAddresses();
          return;
        }
      } catch (_) {}
      // Optimistic local update
      setState(() {
        if (existing != null) {
          final idx = _addresses.indexWhere((a) => a.id == existing.id);
          if (idx != -1) _addresses[idx] = result;
        } else {
          _addresses.add(result);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kCream,
      appBar: AppBar(
        title: const Text('Saved Addresses'),
        leading: IconButton(icon: const Icon(Icons.arrow_back_rounded), onPressed: () => context.pop()),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEditAddress(),
        backgroundColor: kPrimary,
        icon: const Icon(Icons.add_location_alt_rounded, color: kWhite),
        label: const Text('Add Address', style: TextStyle(color: kWhite, fontWeight: FontWeight.w700)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: _loading
          ? const JabaLoader()
          : _addresses.isEmpty
              ? _emptyState()
              : RefreshIndicator(
                  color: kPrimary,
                  onRefresh: _fetchAddresses,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                    itemCount: _addresses.length,
                    itemBuilder: (_, i) => _addressCard(_addresses[i], i),
                  ),
                ),
    );
  }

  Widget _emptyState() => Center(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(
        width: 80, height: 80,
        decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), shape: BoxShape.circle),
        child: const Icon(Icons.location_off_rounded, size: 36, color: kPrimary),
      ),
      const SizedBox(height: 16),
      const Text('No saved addresses', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      const SizedBox(height: 8),
      Text('Add your delivery addresses for\nquicker checkout', style: TextStyle(color: kGrey, fontSize: 13), textAlign: TextAlign.center),
    ]).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
  );

  Widget _addressCard(Address address, int index) {
    final icon = _labelIcons[address.label] ?? Icons.place_rounded;
    final color = _labelColors[address.label] ?? kGrey;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite,
        borderRadius: BorderRadius.circular(18),
        border: address.isDefault ? Border.all(color: kPrimary.withOpacity(0.3), width: 1.5) : null,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _addOrEditAddress(existing: address),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              // Icon
              Container(
                width: 46, height: 46,
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: 14),
              // Address details
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(address.label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  if (address.isDefault) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: kPrimary.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                      child: const Text('Default', style: TextStyle(color: kPrimary, fontSize: 10, fontWeight: FontWeight.w700)),
                    ),
                  ],
                ]),
                const SizedBox(height: 4),
                Text(address.address, style: const TextStyle(color: kGrey, fontSize: 12), maxLines: 2, overflow: TextOverflow.ellipsis),
              ])),
              // Actions
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded, color: kGrey, size: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onSelected: (val) {
                  if (val == 'default') _setDefault(address);
                  else if (val == 'edit') _addOrEditAddress(existing: address);
                  else if (val == 'delete') _deleteAddress(address);
                },
                itemBuilder: (_) => [
                  if (!address.isDefault)
                    const PopupMenuItem(value: 'default', child: Row(children: [
                      Icon(Icons.check_circle_outline_rounded, size: 18, color: kPrimary),
                      SizedBox(width: 10), Text('Set as Default'),
                    ])),
                  const PopupMenuItem(value: 'edit', child: Row(children: [
                    Icon(Icons.edit_rounded, size: 18, color: kGrey),
                    SizedBox(width: 10), Text('Edit'),
                  ])),
                  const PopupMenuItem(value: 'delete', child: Row(children: [
                    Icon(Icons.delete_outline_rounded, size: 18, color: kError),
                    SizedBox(width: 10), Text('Delete', style: TextStyle(color: kError)),
                  ])),
                ],
              ),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 300.ms, delay: (50 * index).ms).slideX(begin: 0.05);
  }
}

// â”€â”€â”€ Add/Edit Address Bottom Sheet â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _AddAddressSheet extends StatefulWidget {
  final String customerId;
  final Address? existing;
  const _AddAddressSheet({required this.customerId, this.existing});
  @override
  State<_AddAddressSheet> createState() => _AddAddressSheetState();
}

class _AddAddressSheetState extends State<_AddAddressSheet> {
  final _addressCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  String _selectedLabel = 'Home';
  bool _searching = false;
  List<Map<String, dynamic>> _suggestions = [];
  double _lat = -1.2921;
  double _lng = 36.8219;

  static const _labels = ['Home', 'Work', 'Gym', 'Other'];

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      _addressCtrl.text = widget.existing!.address;
      _selectedLabel = widget.existing!.label;
      _lat = widget.existing!.lat;
      _lng = widget.existing!.lng;
    }
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchPlaces(String query) async {
    if (query.length < 3) {
      setState(() => _suggestions = []);
      return;
    }
    setState(() => _searching = true);
    try {
      // Route via backend proxy — no client-side Maps key (mirrors checkout_screen).
      final r = await http.get(Uri.parse('${Env.apiBase}/api/places/search?input=${Uri.encodeComponent(query)}'));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        final predictions = data['predictions'] as List? ?? [];
        setState(() => _suggestions = predictions.map<Map<String, dynamic>>((p) => {
          'description': p['description'],
          'place_id': p['place_id'],
        }).toList());
      }
    } catch (_) {}
    setState(() => _searching = false);
  }

  Future<void> _selectPlace(Map<String, dynamic> place) async {
    _addressCtrl.text = place['description'];
    _searchCtrl.clear();
    setState(() => _suggestions = []);

    // Get place details for lat/lng via backend proxy (returns flat {lat, lng, address}).
    try {
      final r = await http.get(Uri.parse('${Env.apiBase}/api/places/details?placeId=${place['place_id']}'));
      if (r.statusCode == 200) {
        final data = jsonDecode(r.body);
        if (data['lat'] != null && data['lng'] != null) {
          _lat = (data['lat'] as num).toDouble();
          _lng = (data['lng'] as num).toDouble();
          if (data['address'] != null) _addressCtrl.text = data['address'];
        }
      }
    } catch (_) {}
    if (mounted) FocusScope.of(context).unfocus();
  }

  void _save() {
    if (_addressCtrl.text.trim().isEmpty) return;
    Navigator.pop(context, Address(
      id: widget.existing?.id,
      customerId: widget.customerId,
      label: _selectedLabel,
      address: _addressCtrl.text.trim(),
      lat: _lat,
      lng: _lng,
      isDefault: widget.existing?.isDefault ?? false,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: kCream,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Handle
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: kGrey.withOpacity(0.3), borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),
          Text(widget.existing != null ? 'Edit Address' : 'Add New Address',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 20),

          // Label selector
          const Text('Label', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGrey)),
          const SizedBox(height: 10),
          Row(children: _labels.map((l) => Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () => setState(() => _selectedLabel = l),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedLabel == l ? kPrimary : kWhite,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _selectedLabel == l ? kPrimary : kLightGrey, width: 1.5),
                ),
                child: Text(l, style: TextStyle(
                  color: _selectedLabel == l ? kWhite : kDark,
                  fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
          )).toList()),
          const SizedBox(height: 20),

          // Search places
          const Text('Search Location', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGrey)),
          const SizedBox(height: 10),
          TextField(
            controller: _searchCtrl,
            onChanged: _searchPlaces,
            decoration: InputDecoration(
              hintText: 'Search for a place in Kenya...',
              prefixIcon: const Icon(Icons.search_rounded, color: kGrey),
              suffixIcon: _searching ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary))) : null,
              filled: true,
              fillColor: kWhite,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),

          // Suggestions
          if (_suggestions.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 8),
              constraints: const BoxConstraints(maxHeight: 160),
              decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(14),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12)]),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _suggestions.length,
                separatorBuilder: (_, __) => const Divider(height: 1, color: kLightGrey),
                itemBuilder: (_, i) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_rounded, color: kPrimary, size: 18),
                  title: Text(_suggestions[i]['description'], style: const TextStyle(fontSize: 13)),
                  onTap: () => _selectPlace(_suggestions[i]),
                ),
              ),
            ),

          const SizedBox(height: 16),

          // Manual address entry
          const Text('Delivery Address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kGrey)),
          const SizedBox(height: 10),
          TextField(
            controller: _addressCtrl,
            maxLines: 2,
            decoration: InputDecoration(
              hintText: 'Full delivery address or building name',
              filled: true,
              fillColor: kWhite,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 24),

          // Save button
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: Text(widget.existing != null ? 'Update Address' : 'Save Address',
                style: const TextStyle(color: kWhite, fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
          const SizedBox(height: 12),
        ])),
      ),
    );
  }
}




