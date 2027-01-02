import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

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
  final _authEmailCtrl = TextEditingController();
  final _shopNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  final AuthService _authService = AuthService();

  String _selectedCategory = ShopRegistrationData.categories.first;
  bool _requestVoucherSalesAccount = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  bool _isCheckingAccount = false;
  bool _isFetchingLocation = false;
  bool _isAccountVerified = false;
  bool _isAccountNotFound = false;
  bool _obscurePassword = true;
  double? _latitude;
  double? _longitude;
  String? _verifiedUid;
  String? _verifiedEmail;
  String? _verifiedUserLabel;
  String? _accountErrorMessage;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    unawaited(_prefillFromActiveUser());
  }

  @override
  void dispose() {
    _authEmailCtrl.dispose();
    _shopNameCtrl.dispose();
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
    if (user == null || user.isAnonymous) return;

    final email = (user.email ?? '').trim();
    if (email.isNotEmpty) {
      _authEmailCtrl.text = email;
      if (_emailCtrl.text.isEmpty) _emailCtrl.text = email;
      await _verifyShopSphereAccount();
    }
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _verifyShopSphereAccount() async {
    final identifier = _authEmailCtrl.text.trim();
    if (identifier.isEmpty) {
      setState(() {
        _isAccountVerified = false;
        _isAccountNotFound = false;
        _verifiedUid = null;
        _verifiedEmail = null;
        _verifiedUserLabel = null;
        _accountErrorMessage =
            'Masukkan Email (atau Username) yang terdaftar di Shop Sphere. '
            'Jika belum memiliki akun, segera daftar di User Registration.';
      });
      return;
    }

    setState(() {
      _isCheckingAccount = true;
      _isAccountNotFound = false;
      _accountErrorMessage = null;
      _errorMessage = null;
    });

    try {
      String? resolvedEmail = identifier.contains('@')
          ? identifier.toLowerCase()
          : await _authService.resolveEmailFromIdentifier(identifier);

      if (resolvedEmail == null ||
          !ShopRegistrationData.isValidEmail(resolvedEmail)) {
        if (!mounted) return;
        setState(() {
          _isCheckingAccount = false;
          _isAccountVerified = false;
          _isAccountNotFound = true;
          _verifiedUid = null;
          _verifiedEmail = null;
          _verifiedUserLabel = null;
          _accountErrorMessage =
              'Email atau username "$identifier" belum terdaftar di Shop Sphere. '
              'Silakan periksa kembali atau daftar di User Registration.';
        });
        return;
      }

      User? user = FirebaseAuth.instance.currentUser;
      final isMatchingActiveSession =
          user != null &&
          !user.isAnonymous &&
          (user.email ?? '').trim().toLowerCase() == resolvedEmail;

      // Bila belum login atau login dengan email berbeda, autentikasi memakai
      // Email & Password akun Shop Sphere.
      if (!isMatchingActiveSession) {
        final password = _passwordCtrl.text;
        if (password.length < 6) {
          if (!mounted) return;
          setState(() {
            _isCheckingAccount = false;
            _isAccountVerified = false;
            _verifiedUid = null;
            _verifiedEmail = null;
            _accountErrorMessage =
                'Masukkan Password akun Shop Sphere (min. 6 karakter) untuk '
                'memverifikasi $resolvedEmail.';
          });
          return;
        }

        try {
          final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: resolvedEmail,
            password: password,
          );
          user = cred.user;
        } on FirebaseAuthException catch (authError) {
          if (!mounted) return;
          final isUserNotFound = authError.code == 'user-not-found';
          setState(() {
            _isCheckingAccount = false;
            _isAccountVerified = false;
            _isAccountNotFound = isUserNotFound;
            _verifiedUid = null;
            _verifiedEmail = null;
            _accountErrorMessage = switch (authError.code) {
              'invalid-credential' ||
              'wrong-password' ||
              'user-not-found' =>
                'Akun Shop Sphere tidak ditemukan atau password salah. '
                    'Jika belum memiliki akun, segera daftar di User Registration.',
              _ =>
                authError.message ??
                    'Verifikasi login gagal (${authError.code}).',
            };
          });
          return;
        }
      }

      if (user == null) {
        if (!mounted) return;
        setState(() {
          _isCheckingAccount = false;
          _isAccountVerified = false;
          _accountErrorMessage = 'Gagal mendapatkan sesi akun Shop Sphere.';
        });
        return;
      }

      // Cek apakah akun benar-benar terdaftar di node terpusat `users/$uid`.
      final userNode = await _safeGetMap('users/${user.uid}');
      final userStatus = (userNode?['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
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
          userNode?['hasShopAccount'] == true ||
          userNode?['isShopMember'] == true ||
          userNode?['isShopRegistered'] == true ||
          allowedShopRoles.contains(userRole);

      if (!isRegisteredInShopSphere) {
        if (!mounted) return;
        setState(() {
          _isCheckingAccount = false;
          _isAccountVerified = false;
          _isAccountNotFound = true;
          _verifiedUid = null;
          _verifiedEmail = null;
          _verifiedUserLabel = null;
          _accountErrorMessage =
              'Email ($resolvedEmail) belum terdaftar di Shop Sphere. '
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
      final email = (userNode?['email'] ?? user.email ?? resolvedEmail)
          .toString()
          .trim();
      final phone = (userNode?['phoneNumber'] ?? '').toString().trim();

      if (!mounted) return;
      setState(() {
        _isCheckingAccount = false;
        _isAccountVerified = true;
        _isAccountNotFound = false;
        _verifiedUid = user!.uid;
        _verifiedEmail = email.toLowerCase();
        _verifiedUserLabel =
            'Akun terverifikasi: $displayName ($email). '
            'Silakan lanjutkan pendaftaran toko.';
        _accountErrorMessage = null;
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
        _isCheckingAccount = false;
        _isAccountVerified = false;
        _accountErrorMessage = 'Gagal memverifikasi akun Shop Sphere: $e';
      });
    }
  }

  Future<void> _handleGoToUserRegistration() async {
    final router = GoRouter.of(context);
    final hasRoute = router.configuration.routes.any(
      (r) => r is GoRoute && r.path == AppRoutes.userRegistration,
    );
    if (hasRoute) {
      context.push(AppRoutes.userRegistration);
      return;
    }

    final result = await openShopSphereUserRegistration(
      // Ganti ke `ShopSphereLinks.playStoreUrl` setelah listing Play Store aktif.
      fallbackUrl: ShopSphereLinks.webUserRegistrationUrl,
    );

    if (!mounted) return;
    switch (result) {
      case ShopSphereLaunchResult.openedApp:
        break;
      case ShopSphereLaunchResult.openedFallback:
        showCenterSnackBar(
          context,
          'Membuka halaman User Registration Shop Sphere di browser. '
          'Setelah akun selesai dibuat, kembali ke Seller Sphere untuk '
          'memverifikasi email Anda.',
          duration: const Duration(seconds: 4),
        );
        break;
      case ShopSphereLaunchResult.failed:
        showCenterSnackBar(
          context,
          'Tidak dapat membuka Shop Sphere ataupun halaman registrasi. '
          'Silakan instal aplikasi Shop Sphere atau buka '
          '${ShopSphereLinks.webUserRegistrationUrl}.',
          isError: true,
          duration: const Duration(seconds: 5),
        );
        break;
    }
  }

  Future<void> _handleFetchLocation() async {
    if (_isFetchingLocation) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isFetchingLocation = true;
      _errorMessage = null;
    });

    try {
      final result = await LocationService.getCurrentLocationWithAddress();
      if (!mounted) return;

      setState(() {
        _latitude = result.latitude;
        _longitude = result.longitude;
        if (result.city != null && result.city!.trim().isNotEmpty) {
          _cityCtrl.text = result.city!.trim();
        }
        if (result.address != null && result.address!.trim().isNotEmpty) {
          _addressCtrl.text = result.address!.trim();
        }
        _isFetchingLocation = false;
      });

      final message = result.hasAddress
          ? 'Koordinat & alamat berhasil diambil otomatis!'
          : 'Koordinat berhasil diambil (${result.latitude.toStringAsFixed(5)}, '
              '${result.longitude.toStringAsFixed(5)}). Silakan lengkapi alamat manual.';
      showCenterSnackBar(
        context,
        message,
        isSuccess: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isFetchingLocation = false);
      showCenterSnackBar(
        context,
        e is StateError
            ? e.message
            : 'Gagal mengambil koordinat lokasi: $e',
        isError: true,
      );
    }
  }

  void _showHelpDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Panduan Pendaftaran Toko'),
        content: const Text(
          '1. Masukkan Email (atau Username) yang terdaftar di Shop Sphere lalu tekan Verifikasi.\n'
          '2. Jika belum memiliki akun Shop Sphere, segera daftar di menu '
          'User Registration terlebih dahulu.\n'
          '3. Setelah akun terverifikasi, lengkapi data toko dan ajukan '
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

    if (!_isAccountVerified || _verifiedUid == null) {
      setState(() {
        _errorMessage =
            'Verifikasi email akun Shop Sphere terlebih dahulu sebelum melanjutkan. '
            'Jika belum memiliki akun, silakan daftar di User Registration.';
      });
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != _verifiedUid) {
      setState(() {
        _isAccountVerified = false;
        _errorMessage =
            'Sesi akun tidak valid. Silakan verifikasi ulang email Shop Sphere Anda.';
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

    setState(() => _isSubmitting = true);

    try {
      // Generate Shop ID unik otomatis via Firebase push().key sehingga tidak
      // bergantung pada nama toko maupun UID pemilik (aman dijual/dipindahtangankan).
      final generatedShopId = FirebaseDatabase.instance
          .ref('shopId')
          .push()
          .key;
      if (generatedShopId == null || generatedShopId.trim().isEmpty) {
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'Gagal membuat Shop ID otomatis. Silakan coba lagi.';
        });
        return;
      }

      final shopId = generatedShopId.trim();
      final submittedAtIso = DateTime.now().toIso8601String();
      final email = _emailCtrl.text.trim();

      final payload = ShopRegistrationPayload(
        shopId: shopId,
        appKey: MatrixAppSource.sellerSphere.key,
        ownerUid: user.uid,
        shopName: _shopNameCtrl.text.trim(),
        category: _selectedCategory,
        email: email,
        phoneNumber: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        tagline: _taglineCtrl.text.trim(),
        latitude: _latitude,
        longitude: _longitude,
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

      showCenterSnackBar(
        context,
        'Pengajuan toko "${payload.shopName}" ($shopId) berhasil dikirim! '
        'Menunggu approval Divisi 9 Matrix Sphere.',
        isSuccess: true,
        duration: const Duration(seconds: 5),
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
    final isAuthenticated = user != null && !user.isAnonymous;
    final needsPassword =
        !isAuthenticated ||
        (user.email ?? '').trim().toLowerCase() !=
            _authEmailCtrl.text.trim().toLowerCase();

    return Scaffold(
      appBar: ShopRegistrationAppBar(onShowHelp: _showHelpDialog),
      body: SafeArea(
        child: ShopRegistrationBody(
          formKey: _formKey,
          authEmailController: _authEmailCtrl,
          shopNameController: _shopNameCtrl,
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
          isCheckingAccount: _isCheckingAccount,
          isFetchingLocation: _isFetchingLocation,
          isAuthenticated: isAuthenticated,
          needsPassword: needsPassword,
          isAccountVerified: _isAccountVerified,
          isAccountNotFound: _isAccountNotFound,
          obscurePassword: _obscurePassword,
          latitude: _latitude,
          longitude: _longitude,
          verifiedUserLabel: _verifiedUserLabel,
          accountErrorMessage: _accountErrorMessage,
          errorMessage: _errorMessage,
          onAuthEmailChanged: (val) {
            final changedFromVerified =
                _isAccountVerified &&
                val.trim().toLowerCase() != (_verifiedEmail ?? '');
            if (changedFromVerified ||
                _isAccountNotFound ||
                _accountErrorMessage != null) {
              setState(() {
                if (changedFromVerified) {
                  _isAccountVerified = false;
                  _verifiedUid = null;
                  _verifiedEmail = null;
                  _verifiedUserLabel = null;
                }
                _isAccountNotFound = false;
                _accountErrorMessage = null;
              });
            } else {
              setState(() {});
            }
          },
          onPasswordChanged: (_) {
            if (_isAccountNotFound || _accountErrorMessage != null) {
              setState(() {
                _isAccountNotFound = false;
                _accountErrorMessage = null;
              });
            }
          },
          onVerifyAccount: _verifyShopSphereAccount,
          onGoToUserRegistration: _handleGoToUserRegistration,
          onFetchLocation: _handleFetchLocation,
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
