// matrixsphere/apps/seller_sphere/lib/presentations/auth/Registrations/seller_shop_regitration_screen.dart
import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

class ShopRegistrationScreen extends StatefulWidget {
  final String usersPath;
  final String? initialOwnerUid;
  final VoidCallback? onRegistrationSuccess;
  final VoidCallback? onBackToLogin;

  const ShopRegistrationScreen({
    super.key,
    this.usersPath = 'users',
    this.initialOwnerUid,
    this.onRegistrationSuccess,
    this.onBackToLogin,
    required String ownerUid,
  });

  @override
  State<ShopRegistrationScreen> createState() => _ShopRegistrationScreenState();
}

class _ShopRegistrationScreenState extends State<ShopRegistrationScreen> {
  static const String _appKey = 'seller_sphere';
  static const String _appTitle = 'Seller Sphere';
  static const String _packageName = 'com.seller.sphere';
  static const String _routeName = '/auth/shopId/register';
  static const String _matrixApprovalsPath = 'matrix_shop_approvals';

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();
  final _shopCategoryController = TextEditingController();
  final _addressController = TextEditingController();
  final _loctionNoteController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final ImagePicker _imagePicker = ImagePicker();
  final ImgbbService _imgbbService = ImgbbService();

  File? _shopPhotoFile;
  String? _uploadedShopPhotoUrl;
  double? _shopLatitude;
  double? _shopLongitude;

  bool _isLoading = false;
  bool _isFetchingLocation = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreedToTerms = true;

  bool get _isAlreadyAuthenticated =>
      FirebaseAuth.instance.currentUser != null ||
      (widget.initialOwnerUid?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      if ((currentUser.displayName ?? '').trim().isNotEmpty) {
        _nameController.text = currentUser.displayName!.trim();
      }
      if ((currentUser.email ?? '').trim().isNotEmpty) {
        _emailController.text = currentUser.email!.trim();
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        AppTelemetryService.instance.setCurrentRoute(_routeName);
        unawaited(
          AppTelemetryService.instance.recordLog(
            app: MatrixAppSource.sellerSphere,
            level: TelemetryLogLevel.info,
            message: 'ShopRegistrationScreen dibuka',
          ),
        );
      } catch (_) {}
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _shopNameController.dispose();
    _shopCategoryController.dispose();
    _addressController.dispose();
    _loctionNoteController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? Colors.red.shade700
              : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk atau gunakan email lain.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'operation-not-allowed':
        return 'Registrasi email/kata sandi belum diaktifkan di Firebase.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda.';
      default:
        return e.message ?? 'Terjadi kesalahan saat registrasi (${e.code}).';
    }
  }

  Future<void> _bindUserTelemetry(String uid) async {
    await crashlyticsService.setUserIdentifier(uid);
    await crashlyticsService.setCustomKey('app_name', _appKey);
    await crashlyticsService.setCustomKey('app_key', _appKey);
    await crashlyticsService.setCustomKey('app_label', _appTitle);
  }

  Future<void> _reportFailure({
    required String reason,
    required Object error,
    StackTrace? stackTrace,
    bool fatal = false,
    Map<String, dynamic> extra = const {},
  }) async {
    final effectiveStack = stackTrace ?? StackTrace.current;

    await crashlyticsService.recordError(
      error,
      effectiveStack,
      reason: reason,
      fatal: fatal,
    );

    await AppTelemetryService.instance.recordCrash(
      app: MatrixAppSource.sellerSphere,
      error: error,
      stackTrace: effectiveStack,
      reason: reason,
      fatal: fatal,
      extra: extra,
    );

    try {
      await crashReportRtdbService.saveReport(
        appKey: _appKey,
        appTitle: _appTitle,
        packageName: _packageName,
        reason: reason,
        message: error.toString(),
        stackTrace: effectiveStack,
        fatal: fatal,
      );
    } catch (_) {}

    await rtdbService.logAppError(
      source: 'ShopRegistrationScreen:$reason',
      error: error,
      stackTrace: effectiveStack,
    );
  }

  Future<void> _pickShopPhoto() async {
    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );
      if (picked == null || !mounted) return;
      setState(() {
        _shopPhotoFile = File(picked.path);
        _uploadedShopPhotoUrl = null;
      });
    } catch (e, stack) {
      await _reportFailure(
        reason: 'pick_shop_photo_failed',
        error: e,
        stackTrace: stack,
        extra: {'route': _routeName},
      );
      _showSnackBar('Gagal memilih foto toko: $e', isError: true);
    }
  }

  Future<void> _captureLocation() async {
    if (_isFetchingLocation) return;
    setState(() => _isFetchingLocation = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw StateError('Layanan lokasi (GPS) perangkat tidak aktif.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Izin akses lokasi tidak diberikan.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;
      setState(() {
        _shopLatitude = position.latitude;
        _shopLongitude = position.longitude;
      });
      _showSnackBar('Titik lokasi pertemuan pembeli berhasil diambil.');
    } catch (e, stack) {
      await _reportFailure(
        reason: 'capture_location_failed',
        error: e,
        stackTrace: stack,
        extra: {'route': _routeName},
      );
      _showSnackBar('Gagal mengambil lokasi: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isFetchingLocation = false);
      }
    }
  }

  Future<String> _resolveShopPhotoUrl() async {
    if ((_uploadedShopPhotoUrl ?? '').trim().isNotEmpty) {
      return _uploadedShopPhotoUrl!.trim();
    }
    if (_shopPhotoFile == null) {
      throw StateError('Foto toko wajib dipilih.');
    }

    final result = await _imgbbService.uploadFile(_shopPhotoFile!);
    final url = result.displayUrl.trim().isNotEmpty
        ? result.displayUrl.trim()
        : result.url.trim();
    if (url.isEmpty) {
      throw StateError('URL foto toko dari server unggahan kosong.');
    }
    _uploadedShopPhotoUrl = url;
    return url;
  }

  /// Menyimpan pengajuan toko beserta foto & titik lokasi pertemuan pembeli.
  /// `shopId` baru akan diterbitkan setelah diverifikasi/disetujui.
  Future<void> _syncPendingShopApplicationToRtdb({
    required String uid,
    required String email,
    required String displayName,
    required String shopName,
    required String shopCategory,
    required String address,
    required String locationNote,
    required String photoUrl,
    required double latitude,
    required double longitude,
    String? phoneNumber,
  }) async {
    final nowIso = DateTime.now().toIso8601String();
    final cleanName = displayName.trim();
    final cleanShopName = shopName.trim();
    final cleanCategory = shopCategory.trim();
    final cleanAddress = address.trim();
    final cleanLocationNote = locationNote.trim();
    final cleanPhone = (phoneNumber ?? '').trim();

    final locationPayload = <String, Object?>{
      'latitude': latitude,
      'longitude': longitude,
      if (cleanLocationNote.isNotEmpty) 'note': cleanLocationNote,
    };

    final approvalPayload = <String, Object?>{
      'uid': uid,
      'ownerUid': uid,
      'ownerName': cleanName,
      'ownerEmail': email,
      if (cleanPhone.isNotEmpty) 'phoneNumber': cleanPhone,
      'shopName': cleanShopName,
      if (cleanCategory.isNotEmpty) 'shopCategory': cleanCategory,
      'address': cleanAddress,
      'shopPhotoUrl': photoUrl,
      'shopLocation': locationPayload,
      'shopId': null,
      'approvalStatus': 'pending',
      'verificationStatus': 'Menunggu Approval MatrixSphere',
      'isMatrixApproved': false,
      'isMatrixVerified': false,
      'matrixAccess': 'pending',
      'submittedAt': nowIso,
      'updatedAt': nowIso,
    };

    final userPayload = <String, Object?>{
      'uid': uid,
      'email': email,
      'displayName': cleanName,
      if (cleanPhone.isNotEmpty) 'phoneNumber': cleanPhone,
      'isActive': true,
      'hasShopAccount': true,
      'hasShopSphereAccount': true,
      'hasSellerAccount': true,
      'isSellerMember': true,
      'shopId': null,
      'shopName': cleanShopName,
      'shopPhotoUrl': photoUrl,
      'shopLocation': locationPayload,
      'role': 'Calon Seller',
      'roles': <String, Object?>{'isShopMember': true, 'isSellerMember': true},
      'approvalStatus': 'pending',
      'verificationStatus': 'Menunggu Approval MatrixSphere',
      'isMatrixApproved': false,
      'isMatrixVerified': false,
      'matrixAccess': 'pending',
      'updatedAt': nowIso,
      'createdAt': nowIso,
    };

    await rtdbService.updateData('${widget.usersPath}/$uid', userPayload);
    await rtdbService.updateData('shop_sphere/$uid', <String, Object?>{
      'uid': uid,
      'displayName': cleanName,
      'email': email,
      if (cleanPhone.isNotEmpty) 'phoneNumber': cleanPhone,
      'shopId': null,
      'shopName': cleanShopName,
      'shopPhotoUrl': photoUrl,
      'shopLocation': locationPayload,
      'isActive': true,
      'joinedAt': nowIso,
      'updatedAt': nowIso,
    });
    await rtdbService.multiPathUpdate({
      '$_matrixApprovalsPath/$uid': approvalPayload,
      'seller_registrations_by_user/$uid/$uid': approvalPayload,
    });
  }

  Future<void> _handleRegistration() async {
    final fullName = _nameController.text.trim();
    final shopName = _shopNameController.text.trim();
    final shopCategory = _shopCategoryController.text.trim();
    final address = _addressController.text.trim();
    final locationNote = _loctionNoteController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text;
    final latitude = _shopLatitude!;
    final longitude = _shopLongitude!;

    await crashlyticsService.log(
      'ShopRegistrationScreen: pengajuan toko "$shopName" ($email)',
    );
    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message:
          'Mengajukan toko baru di Seller Sphere (foto & lokasi pertemuan)',
      extra: {'email': email, 'shopName': shopName},
    );

    User? user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      user = credential.user;
    }

    final resolvedUid = (user?.uid ?? widget.initialOwnerUid ?? '').trim();
    if (resolvedUid.isEmpty) {
      throw FirebaseAuthException(
        code: 'null-user',
        message: 'Gagal menentukan UID pengguna.',
      );
    }

    final resolvedEmail = (user?.email ?? email).trim();
    if (user != null &&
        fullName.isNotEmpty &&
        (user.displayName ?? '').trim() != fullName) {
      await user.updateDisplayName(fullName);
    }

    await _bindUserTelemetry(resolvedUid);
    final photoUrl = await _resolveShopPhotoUrl();

    await _syncPendingShopApplicationToRtdb(
      uid: resolvedUid,
      email: resolvedEmail,
      displayName: fullName,
      shopName: shopName,
      shopCategory: shopCategory,
      address: address,
      locationNote: locationNote,
      photoUrl: photoUrl,
      latitude: latitude,
      longitude: longitude,
      phoneNumber: phone,
    );

    try {
      await analyticsService.setUserContext(
        appKey: _appKey,
        appLabel: _appTitle,
        uid: resolvedUid,
        role: 'Pending Seller',
      );
      await analyticsService.logEvent(
        appKey: _appKey,
        appLabel: _appTitle,
        eventName: 'shop_application_submitted',
        route: _routeName,
        params: <String, Object?>{
          'uid': resolvedUid,
          'shop_name': shopName,
          'approval_status': 'pending',
          'has_phone': phone.isNotEmpty,
          'has_photo': true,
          'has_shop_location': true,
        },
      );
    } catch (_) {}

    await AppTelemetryService.instance.recordLog(
      app: MatrixAppSource.sellerSphere,
      level: TelemetryLogLevel.info,
      message:
          'Pengajuan toko "$shopName" tersimpan dengan uid $resolvedUid, menunggu approval',
      extra: {'uid': resolvedUid, 'shopName': shopName},
    );

    if (!mounted) return;
    _showSnackBar(
      'Pengajuan toko "$shopName" terkirim! Menunggu verifikasi & penerbitan shopId.',
    );
    _handleAfterSubmission();
  }

  void _handleAfterSubmission() {
    if (!mounted) return;
    if (widget.onRegistrationSuccess != null) {
      widget.onRegistrationSuccess!();
      return;
    }
    _handleBackToLogin();
  }

  void _handleBackToLogin() {
    if (widget.onBackToLogin != null) {
      widget.onBackToLogin!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(false);
    } else {
      AppNavigation.pushToLogin(context);
    }
  }

  Future<void> _submitRegistration() async {
    if (_isLoading) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_shopPhotoFile == null &&
        (_uploadedShopPhotoUrl ?? '').trim().isEmpty) {
      _showSnackBar(
        'Foto toko wajib diunggah sebelum mengirim pendaftaran.',
        isError: true,
      );
      return;
    }

    if (_shopLatitude == null || _shopLongitude == null) {
      _showSnackBar(
        'Titik lokasi toko / pertemuan dengan pembeli wajib diambil.',
        isError: true,
      );
      return;
    }

    if (!_agreedToTerms) {
      _showSnackBar(
        'Silakan setujui syarat & ketentuan penggunaan terlebih dahulu.',
        isError: true,
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    try {
      await _handleRegistration();
    } on FirebaseAuthException catch (e, stack) {
      await _reportFailure(
        reason: 'seller_shop_registration_auth_exception',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email, 'code': e.code},
      );
      _showSnackBar(_mapFirebaseAuthError(e), isError: true);
    } catch (e, stack) {
      await _reportFailure(
        reason: 'seller_shop_registration_error',
        error: e,
        stackTrace: stack,
        fatal: false,
        extra: {'email': email},
      );
      _showSnackBar('Terjadi kesalahan saat mendaftar: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bottomSafePadding = MediaQuery.of(context).padding.bottom + 24;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajukan Toko Seller Sphere'),
        centerTitle: true,
        elevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(24, 16, 24, bottomSafePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          size: 36,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Daftar & Ajukan Toko',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Lengkapi data toko, foto toko, dan titik lokasi pertemuan dengan pembeli. Akses Seller aktif setelah disetujui dan memiliki shopId.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                    const SizedBox(height: 28),

                    TextFormField(
                      controller: _nameController,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      autofillHints: const [AutofillHints.name],
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap Pemilik / Pengaju',
                        hintText: 'Contoh: Budi Santoso',
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama lengkap wajib diisi';
                        }
                        if (text.length < 3) {
                          return 'Nama lengkap minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _shopNameController,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nama Toko',
                        hintText: 'Contoh: Toko Berkah Jaya',
                        prefixIcon: Icon(Icons.store_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Nama toko wajib diisi';
                        }
                        if (text.length < 3) {
                          return 'Nama toko minimal 3 karakter';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _shopCategoryController,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Kategori Toko (Opsional)',
                        hintText: 'Contoh: Fashion, Elektronik, Kuliner',
                        prefixIcon: Icon(Icons.category_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _addressController,
                      enabled: !_isLoading,
                      maxLines: 2,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Lengkap Toko',
                        hintText: 'Jl. ...',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final text = value?.trim() ?? '';
                        if (text.isEmpty) {
                          return 'Alamat toko wajib diisi';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Foto Toko
                    Text(
                      'Foto Toko / Lokasi',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: _isLoading ? null : _pickShopPhoto,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 170,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outline),
                        ),
                        child: _shopPhotoFile != null
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  _shopPhotoFile!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                              )
                            : const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.add_a_photo_outlined, size: 36),
                                  SizedBox(height: 8),
                                  Text('Ketuk untuk memilih foto toko'),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Titik Lokasi Pertemuan Pembeli
                    Text(
                      'Titik Lokasi Toko (Titik Pertemuan Pembeli)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _isLoading || _isFetchingLocation
                          ? null
                          : _captureLocation,
                      icon: _isFetchingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location),
                      label: Text(
                        _shopLatitude != null && _shopLongitude != null
                            ? 'Terkunci: ${_shopLatitude!.toStringAsFixed(6)}, ${_shopLongitude!.toStringAsFixed(6)}'
                            : 'Ambil Titik Lokasi GPS Saat Ini',
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextFormField(
                      controller: _loctionNoteController,
                      enabled: !_isLoading,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Catatan Titik Pertemuan Pembeli (Opsional)',
                        hintText:
                            'Contoh: Depan gerbang utama / area parkir toko',
                        prefixIcon: Icon(Icons.pin_drop_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _emailController,
                      enabled: !_isLoading && !_isAlreadyAuthenticated,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(
                        labelText: 'Alamat Email',
                        hintText: 'nama@email.com',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        final email = value?.trim() ?? '';
                        if (email.isEmpty) {
                          return 'Email wajib diisi';
                        }
                        final emailRegex = RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        );
                        if (!emailRegex.hasMatch(email)) {
                          return 'Masukkan format email yang valid';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _phoneController,
                      enabled: !_isLoading,
                      keyboardType: TextInputType.phone,
                      textInputAction: _isAlreadyAuthenticated
                          ? TextInputAction.done
                          : TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      decoration: const InputDecoration(
                        labelText: 'Nomor WhatsApp / Telepon (Opsional)',
                        hintText: '081234567890',
                        prefixIcon: Icon(Icons.phone_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),

                    if (!_isAlreadyAuthenticated) ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        enabled: !_isLoading,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        decoration: InputDecoration(
                          labelText: 'Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Kata sandi wajib diisi';
                          }
                          if (value.length < 6) {
                            return 'Kata sandi minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmPasswordController,
                        enabled: !_isLoading,
                        obscureText: _obscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submitRegistration(),
                        decoration: InputDecoration(
                          labelText: 'Konfirmasi Kata Sandi',
                          prefixIcon: const Icon(Icons.lock_reset_outlined),
                          border: const OutlineInputBorder(),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirmPassword =
                                    !_obscureConfirmPassword;
                              });
                            },
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Konfirmasi kata sandi wajib diisi';
                          }
                          if (value != _passwordController.text) {
                            return 'Konfirmasi kata sandi tidak cocok';
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 12),

                    CheckboxListTile(
                      value: _agreedToTerms,
                      onChanged: _isLoading
                          ? null
                          : (val) {
                              setState(() {
                                _agreedToTerms = val ?? false;
                              });
                            },
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Saya menyetujui syarat, ketentuan, dan proses approval toko oleh MatrixSphere.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submitRegistration,
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Kirim Pengajuan Toko',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Sudah memiliki akun?'),
                        TextButton(
                          onPressed: _isLoading ? null : _handleBackToLogin,
                          child: const Text(
                            'Masuk di Sini',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
