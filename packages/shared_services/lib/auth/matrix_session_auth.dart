import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class MatrixSessionAuth extends ChangeNotifier {
  static final MatrixSessionAuth instance = MatrixSessionAuth();

  bool _isAuthenticated = false;
  String? _activeUserEmail;
  String? _shopUid;
  String? _shopId;
  String? _sellerEmployeeId;
  String? _matrixEmployeeId;
  String? _loginMethod; // e.g. 'emailPassword', 'otp', 'google', 'whatsapp'

  bool get isAuthenticated => _isAuthenticated;
  String? get activeUserEmail => _activeUserEmail;
  String? get shopUid => _shopUid;
  String? get shopId => _shopId;
  String? get sellerEmployeeId => _sellerEmployeeId;
  String? get matrixEmployeeId => _matrixEmployeeId;
  String? get loginMethod => _loginMethod;

  bool get canAccessMatrixSphere =>
      _isAuthenticated &&
      (_matrixEmployeeId != null && _matrixEmployeeId!.isNotEmpty);

  Future<void> syncWithFirebaseAuth({FirebaseAuth? auth}) async {
    final user = (auth ?? FirebaseAuth.instance).currentUser;
    if (user == null) {
      signOutSession();
      return;
    }
    _isAuthenticated = true;
    _shopUid = user.uid;
    _activeUserEmail = user.email ?? _activeUserEmail;
    notifyListeners();
  }

  // Kompatibel dengan pemanggilan lama
  void signInSession({
    required String email,
    String? shopUid,
    String? loginMethod,
  }) {
    _isAuthenticated = true;
    _activeUserEmail = email;
    _shopUid = shopUid ?? _shopUid;
    _loginMethod = loginMethod ?? _loginMethod;
    notifyListeners();
  }

  // Dipanggil setelah unifiedService membaca bindings dari Firebase RTDB
  void bindIdentity({
    required String shopUid,
    String? email,
    String? loginMethod,
    String? shopId,
    String? sellerEmployeeId,
    String? matrixEmployeeId,
  }) {
    _isAuthenticated = true;
    _shopUid = shopUid;
    _activeUserEmail = email ?? _activeUserEmail;
    _loginMethod = loginMethod ?? _loginMethod;
    _shopId = shopId;
    _sellerEmployeeId = sellerEmployeeId;
    _matrixEmployeeId = matrixEmployeeId;
    notifyListeners();
  }

  void signOutSession() {
    _isAuthenticated = false;
    _activeUserEmail = null;
    _shopUid = null;
    _shopId = null;
    _sellerEmployeeId = null;
    _matrixEmployeeId = null;
    _loginMethod = null;
    notifyListeners();
  }
}

final matrixSessionAuth = MatrixSessionAuth.instance;
