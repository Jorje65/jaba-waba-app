import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeNotifier>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color;
    final textColor = isDark ? Colors.white : kDark;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), leading: BackButton(onPressed: () => context.pop())),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        _section('Appearance', cardColor, [
          SwitchListTile(
            value: theme.isDark,
            onChanged: (_) => theme.toggle(),
            title: Text('Dark Mode', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor)),
            secondary: Icon(theme.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: kPrimary, size: 20),
          ),
        ]),
        _section('Account', cardColor, [
          _tile(Icons.location_on_rounded, 'Saved Addresses', textColor, () => context.push('/addresses')),
          _tile(Icons.notifications_rounded, 'Notification Preferences', textColor, () {}),
        ]),
        _section('Support', cardColor, [
          _tile(Icons.chat_rounded, 'WhatsApp Support', textColor, () => launchUrl(Uri.parse('https://wa.me/254729844064'))),
          _tile(Icons.phone_rounded, 'Call Support', textColor, () => launchUrl(Uri.parse('tel:+254729844064'))),
          _tile(Icons.help_outline_rounded, 'FAQ', textColor, () {}),
        ]),
        _section('About', cardColor, [
          _tile(Icons.info_outline_rounded, 'About Jaba Waba', textColor, () {}),
          _tile(Icons.description_outlined, 'Terms & Conditions', textColor, () {}),
          _tile(Icons.privacy_tip_outlined, 'Privacy Policy', textColor, () {}),
        ]),
        const SizedBox(height: 20),
        Center(child: Text('Jaba Waba v1.0.0', style: TextStyle(color: kGrey.withOpacity(0.5), fontSize: 12))),
      ]),
    );
  }

  Widget _section(String title, Color? cardColor, List<Widget> children) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Padding(padding: const EdgeInsets.only(left: 4, top: 16, bottom: 8),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: kGrey))),
    Container(decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
      child: Column(children: children)),
  ]);

  Widget _tile(IconData icon, String title, Color textColor, VoidCallback onTap) => ListTile(
    onTap: onTap, leading: Icon(icon, color: kPrimary, size: 20),
    title: Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: textColor)),
    trailing: const Icon(Icons.chevron_right_rounded, size: 18, color: kGrey),
  );
}
