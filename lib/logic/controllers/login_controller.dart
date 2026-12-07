// // matrixsphare/lib/logic/controllers/login_controler.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/data/repositories/login_repository.dart';
import 'package:shared_services/shared_services.dart';

import '../../models/login_auth_method.dart';

class LoginController extends ChangeNotifier {
  final LoginRepository _repository;

  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController identifierController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _obscurePassword = true;
  LoginAuthMethod? _activeMethod;
  String? _savedEmailHint;

  LoginController({LoginRepository? repository})
    : _repository = repository ?? LoginRepository();

  bool get obscurePassword => _obscurePassword;
  LoginAuthMethod? get activeMethod => _activeMethod;
  String? get savedEmailHint => _savedEmailHint;
  bool get isBusy => _activeMethod != null;

  Future<void> init() async {
    final email = await _repository.loadSavedEmail();
    if (email != null && email.isNotEmpty) {
      _savedEmailHint = email;
      if (identifierController.text.trim().isEmpty) {
        identifierController.text = email;
      }
      notifyListeners();
    }
  }

  void togglePasswordVisibility() {
    _obscurePassword = !_obscurePassword;
    notifyListeners();
  }

  Future<void> submitEmailPassword({
    required VoidCallback onSuccess,
    required void Function(String message) onError,
    Future<User?> Function(String identifier, String password)? customHandler,
  }) async {
    if (isBusy) return;
    if (!(formKey.currentState?.validate() ?? false)) return;

    _activeMethod = LoginAuthMethod.credentials;
    notifyListeners();

    try {
      final email = identifierController.text.trim();
      final user = await _repository.loginWithEmailPassword(
        email: email,
        password: passwordController.text,
        customHandler: customHandler,
      );
      await _repository.saveSession(user, fallbackEmail: email);
      onSuccess();
    } on AuthCancelledException {
      // Dibatalkan pengguna
    } on FirebaseAuthException catch (e) {
      onError('Login gagal: ${e.message ?? e.code}');
    } catch (e) {
      onError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      _activeMethod = null;
      notifyListeners();
    }
  }

  Future<void> submitGoogle({
    required VoidCallback onSuccess,
    required void Function(String message) onError,
    Future<User?> Function()? customHandler,
  }) async {
    if (isBusy) return;

    _activeMethod = LoginAuthMethod.google;
    notifyListeners();

    try {
      final user = await _repository.loginWithGoogle(
        customHandler: customHandler,
      );
      await _repository.saveSession(
        user,
        fallbackEmail: identifierController.text.trim(),
      );
      onSuccess();
    } on AuthCancelledException {
      // Dibatalkan pengguna
    } on FirebaseAuthException catch (e) {
      onError('Autentikasi Google gagal: ${e.message ?? e.code}');
    } catch (e) {
      onError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      _activeMethod = null;
      notifyListeners();
    }
  }

  Future<void> submitfacebook({
    required VoidCallback onSuccess,
    required void Function(String message) onError,
    Future<User?> Function()? customHandler,
  }) async {
    if (isBusy) return;

    _activeMethod = LoginAuthMethod.google;
    notifyListeners();

    try {
      final user = await _repository.loginWithFacebook(
        customHandler: customHandler,
      );
      if (user is User) {
        await _repository.saveSession(
          user,
          fallbackEmail: identifierController.text.trim(),
        );
        onSuccess();
      } else {
        onError('Autentikasi Facebook dibatalkan');
      }
    } on AuthCancelledException {
      // Dibatalkan pengguna
    } on FirebaseAuthException catch (e) {
      onError('Autentikasi Facebook gagal: ${e.message ?? e.code}');
    } catch (e) {
      onError('$e'.replaceFirst('Exception: ', ''));
    } finally {
      _activeMethod = null;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    identifierController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}
