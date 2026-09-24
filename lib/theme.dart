import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Premium Color Palette ──────────────────────────────────
const kPrimary = Color(0xFF2D6A4F);
const kPrimaryLight = Color(0xFF40916C);
const kAccent = Color(0xFFFF6B35);
const kGold = Color(0xFFD4A574);
const kBerry = Color(0xFFC44D7B);
const kCream = Color(0xFFFFFBF5);
const kDark = Color(0xFF1A1A1A);
const kDarkSoft = Color(0xFF2D2D2D);
const kGrey = Color(0xFF8E8E93);
const kLightGrey = Color(0xFFF2F2F7);
const kWhite = Color(0xFFFFFFFF);
const kSuccess = Color(0xFF34C759);
const kError = Color(0xFFFF3B30);
const kWarning = Color(0xFFFFCC00);

// Mood colors
const kFocus = Color(0xFF4A9B6F);
const kRecovery = Color(0xFF6B2D5B);
const kSocial = Color(0xFFF4A940);
const kGym = Color(0xFFE8A838);
const kHangover = Color(0xFFA8C44D);
const kCreative = Color(0xFFC44D7B);

class ThemeNotifier extends ChangeNotifier {
  bool _isDark;
  ThemeNotifier(this._isDark);
  bool get isDark => _isDark;
  ThemeMode get mode => _isDark ? ThemeMode.dark : ThemeMode.light;

  Future<void> toggle() async {
    _isDark = !_isDark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', _isDark);
    notifyListeners();
  }
}

final lightTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.light,
  scaffoldBackgroundColor: kCream,
  colorSchemeSeed: kPrimary,
  fontFamily: 'SF Pro Display',
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(color: kDark, fontSize: 18, fontWeight: FontWeight.w700),
    iconTheme: IconThemeData(color: kDark),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kPrimary,
      foregroundColor: kWhite,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: kWhite,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
  ),
  cardTheme: CardTheme(
    color: kWhite,
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  textTheme: const TextTheme(
    headlineLarge: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: kDark, letterSpacing: -1),
    headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: kDark, letterSpacing: -0.5),
    titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: kDark),
    titleMedium: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kDark),
    bodyLarge: TextStyle(fontSize: 15, color: kDark),
    bodyMedium: TextStyle(fontSize: 13, color: kGrey),
    labelSmall: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kGrey, letterSpacing: 0.5),
  ),
);

final darkTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: const Color(0xFF121218),
  colorScheme: ColorScheme.fromSeed(
    seedColor: kPrimary,
    brightness: Brightness.dark,
    surface: const Color(0xFF121218),
    onSurface: Colors.white,
    onPrimary: Colors.white,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: true,
    titleTextStyle: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
    iconTheme: IconThemeData(color: Colors.white),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: kPrimary,
      foregroundColor: kWhite,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xFF1E1E2A),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
    hintStyle: const TextStyle(color: Colors.grey),
    labelStyle: const TextStyle(color: Colors.grey),
  ),
  cardTheme: CardTheme(
    color: const Color(0xFF1E1E2A),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  ),
  floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: kPrimary, foregroundColor: kWhite),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: const Color(0xFF1A1A2E),
    indicatorColor: kPrimary.withOpacity(0.2),
  ),
);
