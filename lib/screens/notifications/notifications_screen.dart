import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications'), leading: BackButton(onPressed: () => context.pop())),
      body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.notifications_none_rounded, size: 64, color: kGrey.withOpacity(0.4)),
        const SizedBox(height: 16),
        const Text('No notifications yet', style: TextStyle(color: kGrey, fontSize: 15)),
        const SizedBox(height: 8),
        const Text('Order updates and offers will appear here', style: TextStyle(color: kGrey, fontSize: 12)),
      ])),
    );
  }
}
