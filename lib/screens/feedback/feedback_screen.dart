import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/api.dart';
import '../../theme.dart';

class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});
  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  String _category = 'product quality';
  final _msgCtrl = TextEditingController();
  bool _submitting = false;

  static const _categories = ['product quality', 'rider experience', 'app experience', 'delivery issue', 'payment issue', 'flavour suggestion', 'complaint', 'compliment'];

  Future<void> _submit() async {
    if (_msgCtrl.text.isEmpty) return;
    setState(() => _submitting = true);
    await context.read<ApiService>().submitFeedback({
      'category': _category,
      'message': _msgCtrl.text,
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Feedback sent! Thank you.'), backgroundColor: kPrimary));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        const Text('Category', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: _categories.map((c) => ChoiceChip(
          selected: _category == c, label: Text(c[0].toUpperCase() + c.substring(1), style: const TextStyle(fontSize: 12)),
          onSelected: (_) => setState(() => _category = c),
          selectedColor: kPrimary.withOpacity(0.15),
          labelStyle: TextStyle(color: _category == c ? kPrimary : kGrey, fontWeight: FontWeight.w600),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          side: BorderSide(color: _category == c ? kPrimary : kLightGrey),
        )).toList()),
        const SizedBox(height: 24),
        const Text('Message', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
        const SizedBox(height: 10),
        TextField(controller: _msgCtrl, maxLines: 5,
          decoration: const InputDecoration(hintText: 'Tell us what\'s on your mind...')),
        const SizedBox(height: 24),
        SizedBox(width: double.infinity, child: ElevatedButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite))
              : const Text('Send Feedback'),
        )),
      ]),
    );
  }
}

