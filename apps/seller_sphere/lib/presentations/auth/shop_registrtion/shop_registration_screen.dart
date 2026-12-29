import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
  final _shopNameCtrl = TextEditingController();
  final _shopIdCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();

  String _selectedCategory = ShopRegistrationData.categories.first;
  bool _requestVoucherSalesAccount = true;
  bool _acceptedTerms = false;
  bool _isSubmitting = false;
  bool _shopIdManuallyEdited = false;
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
    _shopNameCtrl.dispose();
    _shopIdCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _prefillFromActiveUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if ((user.email ?? '').isNotEmpty && _emailCtrl.text.isEmpty) {
      _emailCtrl.text = user.email!;
    }

    try {
      final profile = await UnifiedService.instance.readUserByShopUid(user.uid);
      if (!mounted || profile == null) return;
      final phone = profile['phoneNumber']?.toString().trim() ?? '';
      final email = profile['email']?.toString().trim() ?? '';
      setState(() {
        if (_phoneCtrl.text.isEmpty && phone.isNotEmpty) {
          _phoneCtrl.text = phone;
        }
        if (_emailCtrl.text.isEmpty && email.isNotEmpty) {
          _emailCtrl.text = email;
        }
      });
    } catch (_) {
      // Abaikan error prefill profil
    }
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
          '1. Pastikan Anda sudah login menggunakan akun Shop Sphere.\n'
          '2. Isi data toko dengan lengkap dan pastikan Shop ID unik.\n'
          '3. Setelah dikirim, pengajuan berstatus Pending dan akan '
          'diverifikasi oleh Divisi 9 Matrix Sphere sebelum akses penuh '
          'Seller Sphere aktif.',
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

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _errorMessage =
            'Sesi login tidak ditemukan. Silakan login akun Shop Sphere terlebih dahulu.';
      });
      return;
    }

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_acceptedTerms) {
      setState(() {
        _errorMessage = 'Harap centang pernyataan persetujuan data terlebih dahulu.';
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
      // Cek bentrok Shop ID bila sudah terdaftar.
      Map<String, dynamic>? existingSeller;
      try {
        existingSeller = await rtdbService.getMap('seller/$shopId');
      } catch (_) {
        existingSeller = null;
      }

      if (existingSeller != null && existingSeller.isNotEmpty) {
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
        email: _emailCtrl.text.trim(),
        phoneNumber: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        tagline: _taglineCtrl.text.trim(),
        requestVoucherSalesAccount: _requestVoucherSalesAccount,
        submittedAtIso: DateTime.now().toIso8601String(),
      );

      // 1. Buat node toko pending di seller/{shopId} (status: pending, verified: false)
      await rtdbService.setData('seller/$shopId', payload.toSellerMap());

      // 2. Buat node pending di seller_sphere/shops/{shopId}
      await rtdbService.setData(
        'seller_sphere/shops/$shopId',
        payload.toSellerSphereShopMap(),
      );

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

      // 5. Segarkan sesi SellerRoleGuard (tetap tamu sampai disetujui Divisi 9)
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
        context.go(AppRoutes.home);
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
          shopNameController: _shopNameCtrl,
          shopIdController: _shopIdCtrl,
          emailController: _emailCtrl,
          phoneController: _phoneCtrl,
          addressController: _addressCtrl,
          cityController: _cityCtrl,
          taglineController: _taglineCtrl,
          selectedCategory: _selectedCategory,
          requestVoucherSalesAccount: _requestVoucherSalesAccount,
          acceptedTerms: _acceptedTerms,
          isSubmitting: _isSubmitting,
          isAuthenticated: isAuthenticated,
          activeUid: user?.uid,
          errorMessage: _errorMessage,
          onShopNameChanged: _handleShopNameChanged,
          onShopIdChanged: (val) =>
              _shopIdManuallyEdited = val.trim().isNotEmpty,
          onCategoryChanged: (val) => setState(() => _selectedCategory = val),
          onVoucherSalesChanged: (val) =>
              setState(() => _requestVoucherSalesAccount = val),
          onAcceptedTermsChanged: (val) => setState(() => _acceptedTerms = val),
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
