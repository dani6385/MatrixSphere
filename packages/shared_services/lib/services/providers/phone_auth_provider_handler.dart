import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class PhoneAuthProviderHandler {
  final FirebaseAuth _auth;
  ConfirmationResult? _webConfirmationResult;

  PhoneAuthProviderHandler({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  /// Mengirim kode OTP ke nomor HP dan mengembalikan verificationId.
  /// Mendukung Android/iOS (`verifyPhoneNumber`) maupun Web (`signInWithPhoneNumber`).
  Future<String> sendOtp({
    required String phoneNumber,
    Duration timeout = const Duration(seconds: 60),
    int? forceResendingToken,
    void Function(UserCredential credential)? onAutoVerified,
  }) async {
    final normalizedPhone = phoneNumber.trim();

    if (kIsWeb) {
      final result = await _auth.signInWithPhoneNumber(normalizedPhone);
      _webConfirmationResult = result;
      return result.verificationId;
    }

    final completer = Completer<String>();

    await _auth.verifyPhoneNumber(
      phoneNumber: normalizedPhone,
      timeout: timeout,
      forceResendingToken: forceResendingToken,
      verificationCompleted: (PhoneAuthCredential credential) async {
        try {
          final userCred = await _auth.signInWithCredential(credential);
          onAutoVerified?.call(userCred);
        } catch (_) {}
      },
      verificationFailed: (FirebaseAuthException e) {
        if (!completer.isCompleted) {
          completer.completeError(e);
        }
      },
      codeSent: (String verificationId, int? resendToken) {
        if (!completer.isCompleted) {
          completer.complete(verificationId);
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        if (!completer.isCompleted) {
          completer.complete(verificationId);
        }
      },
    );

    return completer.future;
  }

  /// Verifikasi kode SMS OTP yang dimasukkan user.
  Future<User> verifyOtp({
    required String verificationId,
    required String smsCode,
  }) async {
    final cleanCode = smsCode.trim();
    final UserCredential userCredential;

    if (kIsWeb) {
      final confirmation = _webConfirmationResult;
      if (confirmation == null) {
        throw FirebaseAuthException(
          code: 'session-expired',
          message: 'Sesi OTP tidak ditemukan atau sudah berakhir. Kirim ulang kode OTP.',
        );
      }
      userCredential = await confirmation.confirm(cleanCode);
    } else {
      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: cleanCode,
      );
      userCredential = await _auth.signInWithCredential(credential);
    }

    final user = userCredential.user;
    if (user == null) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal mendapatkan data pengguna setelah verifikasi OTP.',
      );
    }
    _webConfirmationResult = null;
    return user;
  }
}
