import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('BG message: ${message.messageId}');
}

class NotificationService {
  final _messaging = FirebaseMessaging.instance;
  final ApiService _api;

  NotificationService(this._api);

  Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final settings = await _messaging.requestPermission(alert: true, badge: true, sound: true);
    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      final token = await _messaging.getToken();
      if (token != null) await _api.registerFcmToken(token);

      // Subscribe to customer-specific topic
      final prefs = await SharedPreferences.getInstance();
      final customerId = prefs.getString('customer_id');
      if (customerId != null) {
        await _messaging.subscribeToTopic('customer_v2_$customerId');
      }
      // Subscribe to broadcast topic for promos/new flavours
      await _messaging.subscribeToTopic('customers_v2');
    }
    _messaging.onTokenRefresh.listen((token) => _api.registerFcmToken(token));
    FirebaseMessaging.onMessage.listen(_handleForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
  }

  /// Call after login to subscribe with correct customer ID
  Future<void> subscribeCustomer(String customerId) async {
    await _messaging.subscribeToTopic('customer_v2_$customerId');
    await _messaging.subscribeToTopic('customers_v2');
  }

  void _handleForeground(RemoteMessage msg) {
    debugPrint('FG notification: ${msg.notification?.title} - ${msg.notification?.body}');
    // The notification is auto-displayed by the system on Android when app is in foreground
    // if using notification payload (which our backend sends)
  }

  void _handleTap(RemoteMessage msg) {
    debugPrint('Notification tapped: ${msg.data}');
    // Could navigate to order tracking screen based on msg.data['orderId']
  }
}
