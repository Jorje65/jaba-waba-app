import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const _currentVersion = '1.0.0';
const _currentBuild = 1;
const _appName = 'customer';
const _baseUrl = 'https://jaba-waba-delivery.vercel.app';

class UpdateChecker {
  static Future<void> check(BuildContext context) async {
    try {
      final res = await http.get(Uri.parse('$_baseUrl/api/app-version?app=$_appName'));
      if (res.statusCode != 200) return;
      final data = jsonDecode(res.body);
      final serverBuild = data['buildNumber'] ?? 1;
      final forceUpdate = data['forceUpdate'] ?? false;
      final changelog = data['changelog'] ?? 'Bug fixes and improvements';
      final version = data['version'] ?? _currentVersion;

      if (serverBuild > _currentBuild && context.mounted) {
        showDialog(
          context: context,
          barrierDismissible: !forceUpdate,
          builder: (_) => PopScope(
            canPop: !forceUpdate,
            child: AlertDialog(
              title: const Text('Update Available'),
              content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Version $version is available.'),
                const SizedBox(height: 8),
                Text(changelog, style: const TextStyle(fontSize: 13, color: Colors.grey)),
              ]),
              actions: [
                if (!forceUpdate) TextButton(onPressed: () => Navigator.pop(context), child: const Text('Later')),
                ElevatedButton(
                  onPressed: () => launchUrl(Uri.parse('$_baseUrl/api/app-download?app=$_appName'), mode: LaunchMode.externalApplication),
                  child: const Text('Update Now'),
                ),
              ],
            ),
          ),
        );
      }
    } catch (_) {}
  }
}
