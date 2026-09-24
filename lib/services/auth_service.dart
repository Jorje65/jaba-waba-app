import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class AuthService extends ChangeNotifier {
  final ApiService api;
  User? _user;
  String? _verificationId;
  bool _loading = false;
  String? _error;
  bool _firebaseAvailable = false;

  AuthService(this.api);

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get loading => _loading;
  String? get error => _error;
  bool get firebaseAvailable => _firebaseAvailable;

  /// User's display name (from Google or phone)
  String get displayName => _user?.displayName ?? _user?.phoneNumber ?? '';
  String get phoneNumber => _user?.phoneNumber ?? '';
  String get email => _user?.email ?? '';

  Future<void> init() async {
    try {
      _user = FirebaseAuth.instance.currentUser;
      _firebaseAvailable = true;
      if (_user != null) {
        final token = await _user!.getIdToken();
        if (token != null) await api.setToken(token);
      }
    } catch (_) {
      _firebaseAvailable = false;
    }
    notifyListeners();
  }

  // ─── EMAIL/PASSWORD SIGN-UP & SIGN-IN ───────────────────────
  Future<bool> signInWithEmail(String email, String password) async {
    if (!_firebaseAvailable) { _error = 'Auth not available'; notifyListeners(); return false; }
    _loading = true; _error = null; notifyListeners();
    try {
      // Try creating account first (for new users)
      try {
        await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
      } on FirebaseAuthException catch (e) {
        if (e.code == 'email-already-in-use') {
          // Account exists — sign in instead
          await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
        } else {
          rethrow;
        }
      }
      _user = FirebaseAuth.instance.currentUser;
      if (_user != null) {
        final token = await _user!.getIdToken();
        if (token != null) await api.setToken(token);
      }
      _loading = false; notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'wrong-password': _error = 'Incorrect password';
        case 'invalid-credential': _error = 'Incorrect password';
        case 'invalid-email': _error = 'Invalid email address';
        case 'weak-password': _error = 'Password too weak (min 6 characters)';
        case 'too-many-requests': _error = 'Too many attempts. Try again later';
        default: _error = e.message ?? 'Sign-in failed';
      }
      _loading = false; notifyListeners();
      return false;
    } catch (e) {
      _error = 'Sign-in failed: $e';
      _loading = false; notifyListeners();
      return false;
    }
  }

  // ─── GOOGLE SIGN-IN ────────────────────────────────────────
  Future<bool> signInWithGoogle() async {
    if (!_firebaseAvailable) { _error = 'Auth not available'; notifyListeners(); return false; }
    _loading = true; _error = null; notifyListeners();
    try {
      final gSignIn = GoogleSignIn(
        serverClientId: '378598698689-6064539pl5cites84ecrqep7l79etpg1.apps.googleusercontent.com',
        scopes: ['email', 'profile'],
      );
      // Sign out first to ensure fresh account picker
      await gSignIn.signOut();
      final googleUser = await gSignIn.signIn();
      if (googleUser == null) {
        _loading = false; notifyListeners();
        return false; // User cancelled
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      await FirebaseAuth.instance.signInWithCredential(credential);
      _user = FirebaseAuth.instance.currentUser;
      if (_user != null) {
        final token = await _user!.getIdToken();
        if (token != null) await api.setToken(token);
      }
      _loading = false; notifyListeners();
      return true;
    } catch (e) {
      _error = 'Google sign-in failed: $e';
      _loading = false; notifyListeners();
      return false;
    }
  }

  // ─── PHONE OTP ─────────────────────────────────────────────
  Future<void> sendOtp(String phone) async {
    if (!_firebaseAvailable) { _error = 'Auth not available'; notifyListeners(); return; }
    _loading = true; _error = null; notifyListeners();
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phone,
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          _user = FirebaseAuth.instance.currentUser;
          _loading = false; notifyListeners();
        },
        verificationFailed: (e) { _error = e.message ?? 'Failed'; _loading = false; notifyListeners(); },
        codeSent: (id, _) { _verificationId = id; _loading = false; notifyListeners(); },
        codeAutoRetrievalTimeout: (id) => _verificationId = id,
      );
    } catch (e) { _error = '$e'; _loading = false; notifyListeners(); }
  }

  Future<bool> verifyOtp(String code) async {
    if (_verificationId == null) return false;
    _loading = true; _error = null; notifyListeners();
    try {
      final credential = PhoneAuthProvider.credential(verificationId: _verificationId!, smsCode: code);
      await FirebaseAuth.instance.signInWithCredential(credential);
      _user = FirebaseAuth.instance.currentUser;
      if (_user != null) {
        final token = await _user!.getIdToken();
        if (token != null) await api.setToken(token);
      }
      _loading = false; notifyListeners();
      return true;
    } catch (e) { _error = 'Invalid OTP'; _loading = false; notifyListeners(); return false; }
  }

  // ─── SIGN OUT ──────────────────────────────────────────────
  Future<void> signOut() async {
    try { await GoogleSignIn().signOut(); } catch (_) {}
    try { await FirebaseAuth.instance.signOut(); } catch (_) {}
    await api.clearToken();
    _user = null; notifyListeners();
  }

  // ─── HELPERS ───────────────────────────────────────────────
  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('onboarding_complete') ?? false;
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_complete', true);
  }
}
