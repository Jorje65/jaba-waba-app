import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../widgets/jaba_loader.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});
  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<Map<String, dynamic>> _orders = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final ids = prefs.getStringList('my_orders') ?? [];
      if (ids.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }
      final api = context.read<ApiService>();
      final loaded = <Map<String, dynamic>>[];
      for (final id in ids.reversed) {
        try {
          final o = await api.getOrder(id);
          if (o.containsKey('id') || o.containsKey('orderNumber')) loaded.add(o);
        } catch (_) {}
      }
      if (mounted) setState(() { _orders = loaded; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##0', 'en');
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? kDarkSoft : kWhite;
    final textColor = isDark ? kWhite : kDark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Orders', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: _loading
          ? const JabaLoader()
          : _orders.isEmpty
              ? _buildEmpty(context)
              : RefreshIndicator(
                  color: kPrimary,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                    itemCount: _orders.length + 1,
                    itemBuilder: (_, i) {
                      if (i == 0) return _buildHeader(textColor);
                      final o = _orders[i - 1];
                      return _buildOrderCard(o, fmt, cardColor, textColor);
                    },
                  ),
                ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: kPrimary.withOpacity(0.08), shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_rounded, size: 40, color: kPrimary),
          ),
          const SizedBox(height: 20),
          const Text('No orders yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Your order history will appear here', style: TextStyle(color: kGrey.withOpacity(0.8), fontSize: 14)),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity, height: 50,
            child: ElevatedButton(
              onPressed: () => context.go('/shop'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary, foregroundColor: kWhite,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Browse Products', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _buildHeader(Color textColor) {
    final activeCount = _orders.where((o) => !['delivered', 'cancelled'].contains(o['status'])).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_orders.length} orders', style: TextStyle(fontSize: 14, color: kGrey)),
        ])),
        if (activeCount > 0) Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: kAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text('$activeCount active', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kAccent)),
        ),
      ]),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> o, NumberFormat fmt, Color cardColor, Color textColor) {
    final status = (o['status'] ?? 'new').toString();
    final orderNum = o['orderNumber'] ?? '';
    final total = ((o['total'] ?? 0) as num).toDouble();
    final createdAt = DateTime.tryParse(o['createdAt'] ?? '');
    final dateStr = createdAt != null ? DateFormat('MMM d, h:mm a').format(createdAt.toLocal()) : '';
    final items = o['items'] as List? ?? [];
    final itemSummary = items.isNotEmpty
        ? items.take(3).map((i) => '${i['product']?['name'] ?? i['productName'] ?? 'Item'} ${i['quantity']}').join(', ')
        : o['deliveryAddress'] ?? '';

    return GestureDetector(
      onTap: () => context.push('/tracking/${o['id'] ?? orderNum}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: _isActive(status) ? Border.all(color: _statusColor(status).withOpacity(0.3)) : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Top row: order number + total
          Row(children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: _statusColor(status).withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(_statusIcon(status), color: _statusColor(status), size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(orderNum, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: textColor)),
              const SizedBox(height: 2),
              Text(dateStr, style: TextStyle(fontSize: 11, color: kGrey)),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('KES ${fmt.format(total)}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: textColor)),
              const SizedBox(height: 2),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _statusColor(status).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(_statusLabel(status), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _statusColor(status))),
              ),
            ]),
          ]),

          // Items summary
          if (itemSummary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(itemSummary, style: TextStyle(fontSize: 12, color: kGrey), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],

          // Active order progress indicator
          if (_isActive(status)) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: _statusProgress(status),
                backgroundColor: kGrey.withOpacity(0.1),
                valueColor: AlwaysStoppedAnimation(_statusColor(status)),
                minHeight: 4,
              ),
            ),
          ],

          // Reorder button for completed
          if (status == 'delivered') ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity, height: 36,
              child: OutlinedButton.icon(
                onPressed: () => context.push('/shop'),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Order Again', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kPrimary,
                  side: const BorderSide(color: kPrimary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  bool _isActive(String s) => !['delivered', 'cancelled'].contains(s);

  Color _statusColor(String s) => switch (s) {
    'new' => kGold,
    'confirmed' => kPrimary,
    'preparing' => kAccent,
    'dispatched' => kPrimaryLight,
    'delivered' => kSuccess,
    'cancelled' => kError,
    _ => kGrey,
  };

  IconData _statusIcon(String s) => switch (s) {
    'new' => Icons.schedule_rounded,
    'confirmed' => Icons.thumb_up_rounded,
    'preparing' => Icons.blender,
    'dispatched' => Icons.delivery_dining_rounded,
    'delivered' => Icons.check_circle_rounded,
    'cancelled' => Icons.cancel_rounded,
    _ => Icons.receipt_long_rounded,
  };

  double _statusProgress(String s) => switch (s) {
    'new' => 0.15,
    'confirmed' => 0.35,
    'preparing' => 0.55,
    'dispatched' => 0.8,
    _ => 0.0,
  };

  String _statusLabel(String s) => switch (s) {
    'new' => 'Received',
    'confirmed' => 'Confirmed',
    'preparing' => 'Preparing',
    'dispatched' => 'On The Way',
    'delivered' => 'Delivered',
    'cancelled' => 'Cancelled',
    _ => s,
  };
}

