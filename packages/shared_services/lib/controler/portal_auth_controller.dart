// packages/shared_services/lib/controllers/portal_auth_controller.dart
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../shared_services.dart';

class PortalAuthController extends ChangeNotifier {
  LoginPortalConfig _portal;
  MatrixAppSource _appSource;
  LoginPortalConfig get portal => _portal;
  MatrixAppSource get appSource => _appSource;
  final UnifiedService _unifiedService;

  bool isLoading = false;
  String? errorMessage;

  PortalAuthController({
    required LoginPortalConfig portal,
    required MatrixAppSource appSource,
    UnifiedService? unifiedService,
  })  : _portal = portal,
        _appSource = appSource,
        _unifiedService = unifiedService ?? UnifiedService.instance;

  void clearError() {
    if (errorMessage == null) return;
    errorMessage = null;
    notifyListeners();
  }

  void setExternalError(String message) {
    final trimmed = message.trim();
    if (trimmed.isEmpty) return;
    errorMessage = trimmed;
    isLoading = false;
    notifyListeners();
  }

  void updatePortal({
    required LoginPortalConfig portal,
    required MatrixAppSource appSource,
  }) {
    final changed =
        _portal.key != portal.key || _appSource.key != appSource.key;
    _portal = portal;
    _appSource = appSource;
    if (errorMessage != null) {
      errorMessage = null;
    }
    if (changed) {
      notifyListeners();
    }
  }

  Future<User?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final credential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email.trim(), password: password)
          .timeout(const Duration(seconds: 15));

      final user = credential.user;
      if (user == null) {
        throw StateError('FirebaseAuth mengembalikan user null.');
      }

      unawaited(
        _unifiedService.bindUser(user.uid, app: appSource).then(
              (_) => _unifiedService.logEvent(
                appKey: appSource.key,
                appLabel: appSource.label,
                eventName: 'login_success',
                params: <String, Object?>{
                  'portal': portal.key,
                  'uid': user.uid,
                },
              ),
            ),
      );

      return user;
    } on FirebaseAuthException catch (e, st) {
      errorMessage = _mapAuthError(e);
      unawaited(_reportError('login_failed', e, st, extra: {'code': e.code}));
      return null;
    } on TimeoutException catch (e, st) {
      errorMessage = 'Waktu permintaan login habis. Coba lagi.';
      unawaited(_reportError('login_timeout', e, st));
      return null;
    } catch (e, st) {
      errorMessage = 'Terjadi kesalahan saat memproses login.';
      unawaited(_reportError('login_unexpected_error', e, st));
      return null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _reportError(
    String eventName,
    Object error,
    StackTrace stackTrace, {
    Map<String, Object?> extra = const {},
  }) async {
    await _unifiedService
        .logEvent(
          appKey: appSource.key,
          appLabel: appSource.label,
          eventName: eventName,
          params: <String, Object?>{
            'portal': portal.key,
            ...extra,
          },
        )
        .then(
          (_) => _unifiedService.recordCrash(
            app: appSource,
            error: error,
            stackTrace: stackTrace,
            reason: '[$eventName] di portal ${portal.key}',
            fatal: false,
            extra: {'portal': portal.key, ...extra},
          ),
        )
        .catchError((_) {});
  }

  String _mapAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password tidak sesuai.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan login. Coba lagi nanti.';
      case 'network-request-failed':
        return 'Koneksi jaringan bermasalah.';
      default:
        return e.message ?? 'Gagal masuk.';
    }
  }
}
