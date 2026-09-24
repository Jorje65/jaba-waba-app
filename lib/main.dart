import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config/router.dart';
import 'services/api.dart';
import 'services/auth_service.dart';
import 'services/cart_service.dart';
import 'services/notifications.dart';
import 'theme.dart';

void main() async {
  // Catch all Flutter framework errors
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('Flutter error: ${details.exception}');
  };

  runZonedGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ));

    // Firebase init - non-blocking
    try { await Firebase.initializeApp(); } catch (e) { debugPrint('Firebase init failed: $e'); }

    final api = ApiService();
    final auth = AuthService(api);
    try { await auth.init(); } catch (e) { debugPrint('Auth init failed: $e'); }
    try { final n = NotificationService(api); await n.init(); } catch (e) { debugPrint('Notification init failed: $e'); }

    bool isDark = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      isDark = prefs.getBool('dark_mode') ?? false;
    } catch (_) {}

    runApp(
      MultiProvider(
        providers: [
          Provider.value(value: api),
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => CartService()),
          ChangeNotifierProvider(create: (_) => ThemeNotifier(isDark)),
        ],
        child: const JabaWabaApp(),
      ),
    );
  }, (error, stackTrace) {
    debugPrint('Uncaught error: $error\n$stackTrace');
  });
}

class JabaWabaApp extends StatelessWidget {
  const JabaWabaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeNotifier = context.watch<ThemeNotifier>();
    return MaterialApp.router(
      title: 'Jaba Waba',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeNotifier.mode,
      routerConfig: router,
    );
  }
}
