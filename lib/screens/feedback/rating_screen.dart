import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/api.dart';
import '../../theme.dart';

class RatingScreen extends StatefulWidget {
  final String orderId;
  final String? riderName;
  const RatingScreen({super.key, required this.orderId, this.riderName});
  @override
  State<RatingScreen> createState() => _RatingScreenState();
}

class _RatingScreenState extends State<RatingScreen> {
  int _stars = 0;
  final _commentCtrl = TextEditingController();
  final Set<String> _tags = {};
  bool _submitting = false;

  static const _issueTags = ['Fast Delivery', 'Polite', 'Careful Handling', 'Late', 'Poor Communication', 'Damaged Package'];

  Future<void> _submit() async {
    if (_stars == 0) return;
    setState(() => _submitting = true);
    await context.read<ApiService>().submitRating({
      'orderId': widget.orderId,
      'riderRating': _stars,
      'tags': _tags.toList(),
      'comment': _commentCtrl.text,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Thanks for your rating!'), backgroundColor: kPrimary));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rate Delivery'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Center(child: CircleAvatar(radius: 36, backgroundColor: kPrimary.withOpacity(0.1),
          child: const Icon(Icons.delivery_dining_rounded, color: kPrimary, size: 32))),
        const SizedBox(height: 12),
        Center(child: Text(widget.riderName ?? 'Your Rider', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
        const SizedBox(height: 24),
        const Center(child: Text('How was your delivery?', style: TextStyle(fontSize: 15, color: kGrey))),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) =>
          GestureDetector(
            onTap: () => setState(() => _stars = i + 1),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(i < _stars ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 40, color: i < _stars ? kGold : kLightGrey)),
          ),
        )),
        const SizedBox(height: 24),
        Wrap(spacing: 8, runSpacing: 8, children: _issueTags.map((t) => FilterChip(
          selected: _tags.contains(t), label: Text(t, style: const TextStyle(fontSize: 12)),
          onSelected: (v) => setState(() => v ? _tags.add(t) : _tags.remove(t)),
          selectedColor: kPrimary.withOpacity(0.15), checkmarkColor: kPrimary,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          side: BorderSide(color: _tags.contains(t) ? kPrimary : kLightGrey),
        )).toList()),
        const SizedBox(height: 20),
        TextField(controller: _commentCtrl, maxLines: 3,
          decoration: const InputDecoration(hintText: 'Add a comment (optional)')),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite))
              : const Text('Submit Rating'),
        )),
      ]),
    );
  }
}

