import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash/splash_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/otp_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/shop/shop_screen.dart';
import '../screens/product/product_detail_screen.dart';
import '../screens/mood/mood_screen.dart';
import '../screens/cart/cart_screen.dart';
import '../screens/checkout/checkout_screen.dart';
import '../screens/tracking/tracking_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/loyalty/loyalty_screen.dart';
import '../screens/loyalty/referral_screen.dart';
import '../screens/wellness/wellness_screen.dart';
import '../screens/wellness/hydration_screen.dart';
import '../screens/games/games_screen.dart';
import '../screens/feedback/feedback_screen.dart';
import '../screens/feedback/rating_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/settings/addresses_screen.dart';
import '../screens/subscriptions/subscriptions_screen.dart';
import '../widgets/bottom_nav_shell.dart';

final _rootKey = GlobalKey<NavigatorState>();
final _shellKey = GlobalKey<NavigatorState>();

final router = GoRouter(
  navigatorKey: _rootKey,
  initialLocation: '/splash',
  routes: [
    GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/otp', builder: (_, s) => OtpScreen(phone: s.extra as String)),
    ShellRoute(
      navigatorKey: _shellKey,
      builder: (_, __, child) => BottomNavShell(child: child),
      routes: [
        GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/shop', builder: (_, __) => const ShopScreen()),
        GoRoute(path: '/orders', builder: (_, __) => const OrdersScreen()),
        GoRoute(path: '/profile', builder: (_, __) => const ProfileScreen()),
      ],
    ),
    GoRoute(path: '/product/:id', builder: (_, s) => ProductDetailScreen(productId: s.pathParameters['id']!)),
    GoRoute(path: '/mood', builder: (_, __) => const MoodScreen()),
    GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
    GoRoute(path: '/checkout', builder: (_, __) => const CheckoutScreen()),
    GoRoute(path: '/tracking/:id', builder: (_, s) => TrackingScreen(orderId: s.pathParameters['id']!)),
    GoRoute(path: '/loyalty', builder: (_, __) => const LoyaltyScreen()),
    GoRoute(path: '/referral', builder: (_, __) => const ReferralScreen()),
    GoRoute(path: '/wellness', builder: (_, __) => const WellnessScreen()),
    GoRoute(path: '/hydration', builder: (_, __) => const HydrationScreen()),
    GoRoute(path: '/games', builder: (_, __) => const GamesScreen()),
    GoRoute(path: '/feedback', builder: (_, __) => const FeedbackScreen()),
    GoRoute(path: '/rate/:id', builder: (_, s) => RatingScreen(orderId: s.pathParameters['id']!)),
    GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
    GoRoute(path: '/subscriptions', builder: (_, __) => const SubscriptionsScreen()),
    GoRoute(path: '/rewards', builder: (_, __) => const GamesScreen()),
    GoRoute(path: '/settings', builder: (_, __) => const SettingsScreen()),
    GoRoute(path: '/addresses', builder: (_, __) => const AddressesScreen()),
  ],
);
