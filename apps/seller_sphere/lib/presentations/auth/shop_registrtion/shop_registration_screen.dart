import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'data/shop_registration_data.dart';
import 'widgets/shop_registration_appbar.dart';
import 'widgets/shop_registration_body.dart';

class ShopRegistrationScreen extends StatefulWidget {
  final VoidCallback? onSuccess;

  const ShopRegistrationScreen({
    super.key,
    this.onSuccess,
  });

  @override
  State<ShopRegistrationScreen> createState() => _ShopRegistrationScreenState();
}

class _ShopRegistrationScreenState extends State<ShopRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ownerUidCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _shopIdCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  String _selectedCategory = ShopRegistrationData.categories.first;
  bool _requestVoucherSalesAccount = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  bool _isCheckingUid = false;
  bool _isUidVerified = false;
  bool _obscurePassword = true;
  bool _shopIdManuallyEdited = false;
  String? _verifiedUid;
  String? _verifiedUserLabel;
  String? _uidErrorMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _shopIdCtrl.addListener(_onShopIdListener);
    unawaited(_prefillFromActiveUser());
  }

  void _onShopIdListener() {
    if (_shopIdCtrl.text.isEmpty) {
      _shopIdManuallyEdited = false;
    }
  }

  @override
  void dispose() {
    _shopIdCtrl.removeListener(_onShopIdListener);
    _ownerUidCtrl.dispose();
    _shopNameCtrl.dispose();
    _shopIdCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _taglineCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillFromActiveUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _ownerUidCtrl.text = user.uid;
    if ((user.email ?? '').isNotEmpty && _emailCtrl.text.isEmpty) {
      _emailCtrl.text = user.email!;
    }
    await _verifyShopSphereUid();
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _verifyShopSphereUid() async {
    final enteredUid = _ownerUidCtrl.text.trim();
    if (enteredUid.isEmpty) {
      setState(() {
        _isUidVerified = false;
        _verifiedUid = null;
        _verifiedUserLabel = null;
        _uidErrorMessage =
            'Masukkan UID Shop Sphere Anda. Jika belum memiliki UID, '
            'segera daftar di User Registration.';
      });
      return;
    }

    setState(() {
      _isCheckingUid = true;
      _uidErrorMessage = null;
      _errorMessage = null;
    });

    try {
      User? user = FirebaseAuth.instance.currentUser;

      // Bila belum login, autentikasi menggunakan Email & Password akun Shop Sphere
      // agar rules RTDB mengizinkan pembacaan `users/$uid`.
      if (user == null) {
        final email = _emailCtrl.text.trim();
        final password = _passwordCtrl.text;
        if (!ShopRegistrationData.isValidEmail(email) || password.length < 6) {
          if (!mounted) return;
          setState(() {
            _isCheckingUid = false;
            _isUidVerified = false;
            _uidErrorMessage =
                'Untuk memverifikasi UID saat belum login, isi Email dan '
                'Password akun Shop Sphere (min. 6 karakter).';
          });
          return;
        }

        try {
          final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (authError) {
          if (!mounted) return;
          setState(() {
            _isCheckingUid = false;
            _isUidVerified = false;
            _uidErrorMessage = switch (authError.code) {
              'invalid-credential' ||
              'wrong-password' ||
              'user-not-found' =>
                'Akun Shop Sphere tidak ditemukan atau password salah. '
                    'Jika belum memiliki UID, segera daftar di User Registration.',
              _ => authError.message ?? 'Verifikasi login gagal (${authError.code}).',
            };
          });
          return;
        }
      }

      if (user == null || user.uid != enteredUid) {
        if (!mounted) return;
        setState(() {
          _isCheckingUid = false;
          _isUidVerified = false;
          _verifiedUid = null;
          _verifiedUserLabel = null;
          _uidErrorMessage =
              'UID yang dimasukkan tidak cocok dengan akun Shop Sphere yang login.';
        });
        return;
      }

      // Cek apakah UID benar-benar terdaftar di node terpusat `users/$uid`.
      final userNode = await _safeGetMap('users/$enteredUid');
      final rawRoles = userNode?['roles'] is Map
          ? Map<String, dynamic>.from(userNode!['roles'] as Map)
          : const <String, dynamic>{};
      final userStatus = (userNode?['status'] ?? '').toString().trim().toLowerCase();
      final userRole = (userNode?['role'] ?? userNode?['userRole'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      const allowedShopRoles = <String>{
        'pembeli',
        'buyer',
        'customer',
        'member',
        'user',
        'shop',
        'seller',
        'merchant',
        'shop_owner',
        'shop_admin',
        'admin',
      };

      final isRegisteredInShopSphere =
          userStatus == 'buyer' ||
          rawRoles['isBuyer'] == true ||
          userNode?['hasShopAccount'] == true ||
          userNode?['isShopMember'] == true ||
          userNode?['isShopRegistered'] == true ||
          rawRoles['isShopMember'] == true ||
          rawRoles['isSeller'] == true ||
          allowedShopRoles.contains(userRole);

      if (!isRegisteredInShopSphere) {
        if (!mounted) return;
        setState(() {
          _isCheckingUid = false;
          _isUidVerified = false;
          _verifiedUid = null;
          _verifiedUserLabel = null;
          _uidErrorMessage =
              'UID ($enteredUid) belum terdaftar di Shop Sphere. '
              'Segera daftar terlebih dahulu di User Registration.';
        });
        return;
      }

      final displayName =
          (userNode?['displayName'] ??
                  user.displayName ??
                  'Pengguna Shop Sphere')
              .toString()
              .trim();
      final email = (userNode?['email'] ?? user.email ?? '').toString().trim();
      final phone = (userNode?['phoneNumber'] ?? '').toString().trim();

      if (!mounted) return;
      setState(() {
        _isCheckingUid = false;
        _isUidVerified = true;
        _verifiedUid = enteredUid;
        _verifiedUserLabel =
            'UID terverifikasi: $displayName'
            '${email.isNotEmpty ? ' ($email)' : ''}. '
            'Silakan lanjutkan pendaftaran toko.';
        _uidErrorMessage = null;
        if (_emailCtrl.text.isEmpty && email.isNotEmpty) {
          _emailCtrl.text = email;
        }
        if (_phoneCtrl.text.isEmpty && phone.isNotEmpty) {
          _phoneCtrl.text = phone;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCheckingUid = false;
        _isUidVerified = false;
        _uidErrorMessage = 'Gagal memverifikasi UID Shop Sphere: $e';
      });
    }
  }

  void _handleGoToUserRegistration() {
    final router = GoRouter.of(context);
    final hasRoute = router.configuration.routes.any(
      (r) => r is GoRoute && r.path == AppRoutes.userRegistration,
    );
    if (hasRoute) {
      context.push(AppRoutes.userRegistration);
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daftar User Registration'),
        content: const Text(
          'Halaman User Registration tersedia di aplikasi Shop Sphere '
          '(rute /user-registration). Silakan buat akun Shop Sphere terlebih '
          'dahulu untuk mendapatkan UID resmi, lalu kembali ke halaman ini '
          'untuk melanjutkan pendaftaran toko.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _handleShopNameChanged(String value) {
    if (!_shopIdManuallyEdited) {
      final suggested = ShopRegistrationData.normalizeShopId(value);
      _shopIdCtrl.value = TextEditingValue(
        text: suggested,
        selection: TextSelection.collapsed(offset: suggested.length),
      );
    }
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Panduan Pendaftaran Toko'),
        content: const Text(
          '1. Masukkan UID yang terdaftar di Shop Sphere lalu tekan Verifikasi.\n'
          '2. Jika belum memiliki UID Shop Sphere, segera daftar di menu '
          'User Registration terlebih dahulu.\n'
          '3. Setelah UID terverifikasi, lengkapi data toko dan ajukan '
          'untuk approval Divisi 9 Matrix Sphere.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    setState(() => _errorMessage = null);

    if (!_isUidVerified || _verifiedUid == null) {
      setState(() {
        _errorMessage =
            'Verifikasi UID Shop Sphere terlebih dahulu sebelum melanjutkan. '
            'Jika belum memiliki UID, silakan daftar di User Registration.';
      });
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != _verifiedUid) {
      setState(() {
        _isUidVerified = false;
        _errorMessage =
            'Sesi UID tidak valid. Silakan verifikasi ulang UID Shop Sphere Anda.';
      });
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_acceptedTerms) {
      setState(() {
        _errorMessage =
            'Harap centang pernyataan persetujuan data terlebih dahulu.';
      });
      return;
    }

    final shopId = ShopRegistrationData.normalizeShopId(_shopIdCtrl.text);
    if (!ShopRegistrationData.isValidShopId(shopId)) {
      setState(() {
        _errorMessage =
            'Format Shop ID tidak valid. Gunakan A-Z, 0-9, dan _ (3-32 karakter).';
      });
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final submittedAtIso = DateTime.now().toIso8601String();
      final email = _emailCtrl.text.trim();

      // Cek bentrok Shop ID bila sudah terdaftar.
      Map<String, dynamic>? existingShop;
      try {
        existingShop = await rtdbService.getMap('shopId/$shopId');
      } catch (_) {
        existingShop = null;
      }

      if (existingShop != null && existingShop.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _errorMessage =
              'Shop ID "$shopId" sudah digunakan. Silakan gunakan Shop ID lain.';
        });
        return;
      }

      final payload = ShopRegistrationPayload(
        shopId: shopId,
        ownerUid: user.uid,
        shopName: _shopNameCtrl.text.trim(),
        category: _selectedCategory,
        email: email,
        phoneNumber: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        tagline: _taglineCtrl.text.trim(),
        requestVoucherSalesAccount: _requestVoucherSalesAccount,
        submittedAtIso: submittedAtIso,
      );

      // 1. Buat node toko pending terpusat di shopId/{shopId} (status: pending, verified: false)
      await rtdbService.setData('shopId/$shopId', payload.toShopMap());

      // 2. Catat pengajuan awal di approvals/shops/{shopId} dan approvals/users/{uid}
      final submissionId = 'sub_${DateTime.now().millisecondsSinceEpoch}';
      final submissionPayload = <String, Object?>{
        'shopId': shopId,
        'ownerUid': user.uid,
        'submittedByUid': user.uid,
        'submittedAt': payload.submittedAtIso,
        'status': 'pending',
        'approved': false,
        'verified': false,
      };
      try {
        await rtdbService.setData(
          'approvals/shops/$shopId/latestApproval',
          submissionPayload,
        );
        await rtdbService.setData(
          'approvals/shops/$shopId/history/$submissionId',
          submissionPayload,
        );
        await rtdbService.setData(
          'approvals/users/${user.uid}',
          submissionPayload,
        );
      } catch (_) {}

      // 3. Kaitkan ownedShops milik owner (opsional bila rules mengizinkan)
      try {
        await rtdbService.setData(
          'uid_access/${user.uid}/ownedShops/$shopId',
          true,
        );
      } catch (_) {}

      // 4. Catat primaryShopId pada profil user sendiri
      try {
        await rtdbService.updateData('users/${user.uid}', {
          'primaryShopId': shopId,
          'phoneNumber': payload.phoneNumber,
          'updatedAt': payload.submittedAtIso,
        });
      } catch (_) {}

      // 5. Segarkan sesi SellerRoleGuard (menunggu approval Divisi 9)
      await SellerRoleGuard.instance.syncFromUid(user.uid);

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Pengajuan toko "${payload.shopName}" ($shopId) berhasil dikirim! '
              'Menunggu approval Divisi 9 Matrix Sphere.',
            ),
            duration: const Duration(seconds: 5),
          ),
        );

      if (widget.onSuccess != null) {
        widget.onSuccess!();
      } else {
        AppNavigation.pushLoginOption(context);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = 'Gagal mengirim pendaftaran toko: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final isAuthenticated = user != null;

    return Scaffold(
      appBar: ShopRegistrationAppBar(onShowHelp: _showHelpDialog),
      body: SafeArea(
        child: ShopRegistrationBody(
          formKey: _formKey,
          ownerUidController: _ownerUidCtrl,
          shopNameController: _shopNameCtrl,
          shopIdController: _shopIdCtrl,
          emailController: _emailCtrl,
          phoneController: _phoneCtrl,
          addressController: _addressCtrl,
          cityController: _cityCtrl,
          taglineController: _taglineCtrl,
          passwordController: _passwordCtrl,
          selectedCategory: _selectedCategory,
          requestVoucherSalesAccount: _requestVoucherSalesAccount,
          acceptedTerms: _acceptedTerms,
          isSubmitting: _isSubmitting,
          isCheckingUid: _isCheckingUid,
          isAuthenticated: isAuthenticated,
          isUidVerified: _isUidVerified,
          obscurePassword: _obscurePassword,
          verifiedUserLabel: _verifiedUserLabel,
          uidErrorMessage: _uidErrorMessage,
          activeUid: user?.uid,
          errorMessage: _errorMessage,
          onOwnerUidChanged: (val) {
            if (_isUidVerified && val.trim() != _verifiedUid) {
              setState(() {
                _isUidVerified = false;
                _verifiedUid = null;
                _verifiedUserLabel = null;
              });
            }
          },
          onVerifyUid: _verifyShopSphereUid,
          onGoToUserRegistration: _handleGoToUserRegistration,
          onShopNameChanged: _handleShopNameChanged,
          onShopIdChanged: (val) =>
              _shopIdManuallyEdited = val.trim().isNotEmpty,
          onCategoryChanged: (val) => setState(() => _selectedCategory = val),
          onVoucherSalesChanged: (val) =>
              setState(() => _requestVoucherSalesAccount = val),
          onAcceptedTermsChanged: (val) => setState(() => _acceptedTerms = val),
          onToggleObscurePassword: () =>
              setState(() => _obscurePassword = !_obscurePassword),
          onSubmit: _handleSubmit,
          onGoToLogin: () => context.push(AppRoutes.loginOption),
          onDismissError: () {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
        ),
      ),
    );
  }
}
