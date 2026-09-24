import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _showPhone = false;
  bool _obscure = true;

  Future<void> _signInEmail() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid email'), backgroundColor: kError));
      return;
    }
    if (pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters'), backgroundColor: kError));
      return;
    }
    final success = await context.read<AuthService>().signInWithEmail(email, pass);
    if (success && mounted) context.go('/');
  }

  Future<void> _signInGoogle() async {
    final success = await context.read<AuthService>().signInWithGoogle();
    if (success && mounted) context.go('/');
  }

  void _submitPhone() {
    final phone = '+254${_phoneCtrl.text.replaceAll(RegExp(r'^0'), '')}';
    context.read<AuthService>().sendOtp(phone);
    context.push('/otp', extra: phone);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              Container(
                width: 64, height: 64,
                decoration: BoxDecoration(gradient: const LinearGradient(colors: [kPrimary, kPrimaryLight]), borderRadius: BorderRadius.circular(18)),
                child: const Center(child: Text('JW', style: TextStyle(color: kWhite, fontSize: 24, fontWeight: FontWeight.w900))),
              ),
              const SizedBox(height: 32),
              Text('Welcome to\nJaba Waba', style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 8),
              const Text('Sign in to place orders and track deliveries', style: TextStyle(color: kGrey, fontSize: 14)),
              const SizedBox(height: 32),

              // Email field
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: const Icon(Icons.email_outlined, size: 20),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true, fillColor: kLightGrey,
                ),
              ),
              const SizedBox(height: 12),

              // Password field
              TextField(
                controller: _passwordCtrl,
                obscureText: _obscure,
                style: const TextStyle(fontSize: 15),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline, size: 20),
                  suffixIcon: IconButton(icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility, size: 20), onPressed: () => setState(() => _obscure = !_obscure)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true, fillColor: kLightGrey,
                ),
                onSubmitted: (_) => _signInEmail(),
              ),
              const SizedBox(height: 6),
              Text('New here? Just enter your email and create a password', style: TextStyle(fontSize: 11, color: kGrey.withOpacity(0.7))),
              const SizedBox(height: 16),

              // Sign in button
              SizedBox(
                width: double.infinity, height: 52,
                child: ElevatedButton(
                  onPressed: auth.loading ? null : _signInEmail,
                  style: ElevatedButton.styleFrom(backgroundColor: kPrimary, foregroundColor: kWhite, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: auth.loading
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: kWhite))
                      : const Text('Continue', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 16),

              // Divider
              Row(children: [
                Expanded(child: Divider(color: kGrey.withOpacity(0.2))),
                Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text('or', style: TextStyle(color: kGrey.withOpacity(0.6), fontSize: 13))),
                Expanded(child: Divider(color: kGrey.withOpacity(0.2))),
              ]),
              const SizedBox(height: 16),

              // Google Sign-In
              SizedBox(
                width: double.infinity, height: 48,
                child: OutlinedButton.icon(
                  onPressed: auth.loading ? null : _signInGoogle,
                  icon: const Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kError)),
                  label: const Text('Continue with Google', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  style: OutlinedButton.styleFrom(foregroundColor: kDark, side: const BorderSide(color: kLightGrey, width: 1.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ),
              const SizedBox(height: 12),

              // Phone option
              if (!_showPhone)
                Center(child: TextButton(
                  onPressed: () => setState(() => _showPhone = true),
                  child: const Text('Use phone number instead', style: TextStyle(color: kPrimary, fontSize: 13)),
                ))
              else ...[
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  decoration: InputDecoration(
                    prefixIcon: const Padding(padding: EdgeInsets.symmetric(horizontal: 14), child: Row(mainAxisSize: MainAxisSize.min, children: [Text('KE +254', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))])),
                    hintText: '712 345 678',
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true, fillColor: kLightGrey,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(width: double.infinity, height: 44, child: ElevatedButton(
                  onPressed: _submitPhone,
                  style: ElevatedButton.styleFrom(backgroundColor: kPrimary, foregroundColor: kWhite, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  child: const Text('Send OTP', style: TextStyle(fontWeight: FontWeight.w700)),
                )),
              ],

              if (auth.error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(auth.error!, style: const TextStyle(color: kError, fontSize: 12))),

              const SizedBox(height: 20),
              Center(child: TextButton(
                onPressed: () => context.go('/'),
                child: const Text('Browse as Guest', style: TextStyle(color: kGrey)),
              )),
              Center(child: Text("You'll need to sign in to place an order", style: TextStyle(color: kGrey.withOpacity(0.5), fontSize: 11))),
            ],
          ),
        ),
      ),
    );
  }
}
