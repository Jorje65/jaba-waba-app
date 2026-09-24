import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pinput/pinput.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  String _code = '';

  Future<void> _verify() async {
    if (_code.length < 6) return;
    final success = await context.read<AuthService>().verifyOtp(_code);
    if (success && mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final defaultPinTheme = PinTheme(
      width: 48, height: 56,
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(12), border: Border.all(color: kLightGrey)),
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop())),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 20),
          Text('Verify Phone', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Enter the 6-digit code sent to ${widget.phone}', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 40),
          Center(child: Pinput(
            length: 6,
            defaultPinTheme: defaultPinTheme,
            focusedPinTheme: defaultPinTheme.copyWith(decoration: BoxDecoration(color: Theme.of(context).brightness == Brightness.dark ? Color(0xFF1E1E2A) : kWhite, borderRadius: BorderRadius.circular(12), border: Border.all(color: kPrimary, width: 2))),
            onChanged: (v) => _code = v,
            onCompleted: (_) => _verify(),
          )),
          if (auth.error != null) ...[
            const SizedBox(height: 12),
            Text(auth.error!, style: const TextStyle(color: kError, fontSize: 13)),
          ],
          const SizedBox(height: 24),
          SizedBox(width: double.infinity, child: ElevatedButton(
            onPressed: auth.loading ? null : _verify,
            child: auth.loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kWhite))
                : const Text('Verify'),
          )),
          const SizedBox(height: 16),
          Center(child: TextButton(
            onPressed: () => context.read<AuthService>().sendOtp(widget.phone),
            child: const Text('Resend Code', style: TextStyle(color: kPrimary)),
          )),
          const SizedBox(height: 16),
          Center(child: TextButton(
            onPressed: () => context.go('/'),
            child: const Text('Skip for now', style: TextStyle(color: kGrey)),
          )),
        ]),
      ),
    );
  }
}
