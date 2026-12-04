import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_services/auth/auth_prefs_service.dart';


class AuthSessionNotifier extends ChangeNotifier {
  final FirebaseAuth _auth;
  late final StreamSubscription<User?> _authSub;

  bool _isInitialized = false;
  bool _isLoggedIn = false;

  AuthSessionNotifier({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance {
    _authSub = _auth.authStateChanges().listen((_) async {
      await refreshSession();
    });
    refreshSession();
  }

  bool get isInitialized => _isInitialized;
  bool get isLoggedIn => _isLoggedIn;

  Future<void> refreshSession() async {
    final user = _auth.currentUser;
    final savedLoggedIn = await AuthPrefsService.isLoggedIn();
    _isLoggedIn = user != null && savedLoggedIn;
    _isInitialized = true;
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthPrefsService.clearSession();
    await _auth.signOut();
    _isLoggedIn = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub.cancel();
    super.dispose();
  }
}