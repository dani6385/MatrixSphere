import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'edit_profile_screen.dart';
import 'widgets/profile_appbar.dart';
import 'widgets/user_profile_body.dart';

class UserProfileScreen extends StatefulWidget {
  final MatrixAppSource appSource;
  final String companyProfileRoute;
  final String loginRoute;
  final VoidCallback? onOpenWallet;

  const UserProfileScreen({
    super.key,
    this.appSource = MatrixAppSource.matrixSphere,
    this.companyProfileRoute = AppRoutes.companyProfile,
    this.loginRoute = '/login',
    this.onOpenWallet,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  final AuthService _authService = AuthService();
  final UnifiedService _unifiedService = UnifiedService.instance;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _roleController = TextEditingController();
  final TextEditingController _divisionController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();

  UserProfileData _profile = const UserProfileData();
  bool _isLoading = true;
  bool _isLinkingGoogle = false;
  bool _isVerifyingEmail = false;
  bool _canEditPersonal = false;
  bool _canEditOrganization = false;
  String? _primaryShopId;
  String? _employeeId;
  String? _errorMessage;

  /// Edit profil pribadi (termasuk ganti banner & foto) hanya diizinkan pada
  /// Shop Sphere dan dipusatkan di `EditProfileScreen`.
  bool get _canEditPersonalProfile =>
      widget.appSource == MatrixAppSource.shopSphere;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute('/profile');
    unawaited(
      _unifiedService.logScreenView(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        screenName: 'user_profile_screen',
        screenClass: 'UserProfileScreen',
      ),
    );
    unawaited(_loadProfile());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _roleController.dispose();
    _divisionController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _syncControllers(UserProfileData data) {
    _nameController.text = data.displayName;
    _usernameController.text = data.username;
    _roleController.text = data.role;
    _divisionController.text = data.division;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _bioController.text = data.bio;
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw StateError('Sesi pengguna tidak ditemukan.');
      }

      final results = await Future.wait<DataSnapshot>([
        _db.ref('users/${user.uid}').get(),
        _db.ref('uid_access/${user.uid}').get(),
      ]);

      Map<String, dynamic> walletMap = const <String, dynamic>{};
      try {
        final walletSnap = await _db.ref('wallets/${user.uid}').get();
        if (walletSnap.value is Map) {
          walletMap = Map<String, dynamic>.from(walletSnap.value as Map);
        }
      } catch (_) {
        // Node `wallets/$uid` opsional / rules mungkin belum di-deploy; fallback 0.
      }

      final rawBalance = walletMap['balance'] ?? walletMap['balanceIdr'];
      final num resolvedBalance = switch (rawBalance) {
        num n => n,
        String s => num.tryParse(s.trim()) ?? 0,
        _ => 0,
      };
      final rawCurrency = walletMap['currency']?.toString().trim();
      final resolvedCurrency =
          (rawCurrency != null && rawCurrency.isNotEmpty)
              ? rawCurrency.toUpperCase()
              : 'IDR';
      final rawUpdatedAt = walletMap['updatedAt'];
      final int? resolvedUpdatedAt = switch (rawUpdatedAt) {
        int i => i,
        num n => n.toInt(),
        String s => int.tryParse(s.trim()),
        _ => null,
      };

      final userMap = results[0].value is Map
          ? Map<String, dynamic>.from(results[0].value as Map)
          : <String, dynamic>{};
      final accessMap = results[1].value is Map
          ? Map<String, dynamic>.from(results[1].value as Map)
          : <String, dynamic>{};

      final divisionsRaw = accessMap['divisions'];
      final divisionsList = switch (divisionsRaw) {
        List list => list.map((e) => e.toString()).toList(),
        Map map =>
          map.entries
              .where((e) => e.value == true)
              .map((e) => e.key.toString())
              .toList(),
        _ => const <String>[],
      };

      final loaded = UserProfileData(
        displayName:
            (userMap['displayName'] ??
                    userMap['name'] ??
                    user.displayName ??
                    '')
                .toString(),
        username: (userMap['username'] ?? userMap['usernameLower'] ?? '')
            .toString()
            .trim()
            .toLowerCase(),
        email: (userMap['email'] ?? user.email ?? '').toString(),
        role:
            (userMap['role'] ??
                    (divisionsList.isNotEmpty
                        ? 'Divisi ${divisionsList.join(', ')}'
                        : 'Member'))
                .toString(),
        division: divisionsList.isNotEmpty
            ? 'Divisi: ${divisionsList.join(', ')}'
            : (userMap['division'] ?? '-').toString(),
        phone:
            (userMap['phone'] ?? userMap['phoneNumber'] ?? user.phoneNumber ?? '')
                .toString(),
        bio: (userMap['bio'] ?? '').toString(),
        photoUrl: (userMap['photoUrl'] ?? user.photoURL)?.toString(),
        bannerUrl: userMap['bannerUrl']?.toString(),
        balance: resolvedBalance,
        currency: resolvedCurrency,
        balanceUpdatedAt: resolvedUpdatedAt,
        emailVerified: user.emailVerified || userMap['emailVerified'] == true,
        googleLinked:
            user.providerData.any((p) => p.providerId == 'google.com') ||
            userMap['googleLinked'] == true,
        canEditPersonal: _canEditPersonalProfile,
        canEditOrganization: false,
      );

      final loadedShopId =
          (accessMap['primaryShopId'] ?? userMap['primaryShopId'])
              ?.toString()
              .trim();
      final loadedEmpId = accessMap['matrixEmployeeId']?.toString().trim();

      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _primaryShopId =
            (loadedShopId != null && loadedShopId.isNotEmpty)
                ? loadedShopId
                : null;
        _employeeId =
            (loadedEmpId != null && loadedEmpId.isNotEmpty)
                ? loadedEmpId
                : null;
        _canEditPersonal = loaded.canEditPersonal;
        _canEditOrganization = false;
        _isLoading = false;
      });
      _syncControllers(loaded);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil: $e';
      });
    }
  }

  Future<void> _openEditProfileScreen() async {
    if (!_canEditPersonal) return;
    final updated = await Navigator.of(context).push<UserProfileData>(
      MaterialPageRoute<UserProfileData>(
        builder: (_) => EditProfileScreen(
          initialProfile: _profile,
          appSource: widget.appSource,
        ),
      ),
    );
    if (!mounted) return;
    if (updated != null) {
      setState(() => _profile = updated);
      _syncControllers(updated);
    } else {
      // Muat ulang bila banner/foto diperbarui meski form belum menekan Simpan.
      await _loadProfile();
    }
  }

  Future<void> _handleLinkGoogle() async {
    if (_isLinkingGoogle || !_canEditPersonalProfile) return;
    setState(() => _isLinkingGoogle = true);
    try {
      final result = await _authService.linkWithGoogle();
      if (!mounted) return;
      showCenterSnackBar(
        context,
        result.alreadyLinked
            ? 'Akun Google sudah terhubung.'
            : 'Akun berhasil ditautkan ke Google (${result.email ?? '-'}).',
        isSuccess: true,
      );
      await _loadProfile();
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(context, '$e', isError: true);
    } finally {
      if (mounted) setState(() => _isLinkingGoogle = false);
    }
  }

  Future<void> _handleVerifyEmail() async {
    if (_isVerifyingEmail || !_canEditPersonalProfile) return;
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isVerifyingEmail = true);
    try {
      await user.reload();
      final refreshed = _auth.currentUser ?? user;
      if (refreshed.emailVerified) {
        await _db.ref('users/${refreshed.uid}').update(<String, Object?>{
          'emailVerified': true,
          'emailVerifiedAt': ServerValue.timestamp,
          'updatedAt': ServerValue.timestamp,
        });
        if (!mounted) return;
        showCenterSnackBar(
          context,
          'Email Anda sudah terverifikasi!',
          isSuccess: true,
        );
        await _loadProfile();
        return;
      }

      await refreshed.sendEmailVerification();
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Tautan verifikasi dikirim ke ${refreshed.email ?? 'email Anda'}.',
        isSuccess: true,
      );

      final checkNow = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Verifikasi Email'),
          content: Text(
            'Kami sudah mengirim tautan verifikasi ke ${refreshed.email ?? 'email Anda'}. '
            'Klik tautan di Inbox/Spam, lalu tekan "Cek Status".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Nanti'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: const Text('Cek Status'),
            ),
          ],
        ),
      );

      if (checkNow == true) {
        await refreshed.reload();
        final after = _auth.currentUser ?? refreshed;
        if (after.emailVerified) {
          await _db.ref('users/${after.uid}').update(<String, Object?>{
            'emailVerified': true,
            'emailVerifiedAt': ServerValue.timestamp,
            'updatedAt': ServerValue.timestamp,
          });
          if (!mounted) return;
          showCenterSnackBar(
            context,
            'Email berhasil diverifikasi!',
            isSuccess: true,
          );
          await _loadProfile();
        } else if (mounted) {
          showCenterSnackBar(
            context,
            'Email belum terverifikasi. Coba lagi setelah mengklik tautan.',
            isError: true,
          );
        }
      }
    } catch (e) {
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal verifikasi email: $e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isVerifyingEmail = false);
    }
  }

  void _showMyQrDialog() {
    final user = _auth.currentUser;
    if (user == null) return;
    final payload = buildUserQrPayload(
      uid: user.uid,
      employeeId: _employeeId,
      shopId: _primaryShopId,
      name: _profile.displayName.trim().isNotEmpty
          ? _profile.displayName.trim()
          : user.displayName,
    );
    unawaited(
      QrCodeCard.showQrDialog(
        context,
        data: payload,
        title: 'QR UID Saya',
        subtitle: 'Tunjukkan QR ini untuk dipindai admin Seller / Matrix '
            'atau saat transaksi.',
        copyValue: user.uid,
        copyLabel: 'Salin UID',
      ),
    );
  }

  Future<void> _exportTelemetry() async {
    try {
      final uid = _auth.currentUser?.uid;
      final jsonStr = await _unifiedService.exportTelemetryJson(
        app: widget.appSource,
        screen: 'user_profile_screen',
        uid: uid,
        limit: 30,
      );

      final fileName =
          'profile_telemetry_${widget.appSource.key}_${DateTime.now().millisecondsSinceEpoch}.json';
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(jsonEncode(jsonDecode(jsonStr)), flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'Telemetri Profil ${widget.appSource.label}',
        ),
      );
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: e.toString()));
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal mengekspor telemetri: $e',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ProfileAppBar(
        title: 'Profil Pengguna',
        isEditing: false,
        isBusy: _isLoading,
        canEditPersonal: _canEditPersonal && !_isLoading,
        canEditOrganization: _canEditOrganization,
        onToggleEdit: () => unawaited(_openEditProfileScreen()),
        onOpenCompanyProfile: () => context.push(widget.companyProfileRoute),
        onRefresh: () => unawaited(_loadProfile()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => unawaited(_loadProfile()),
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : UserProfileBody(
              profile: _profile,
              appSource: widget.appSource,
              isEditing: false,
              isLinkingGoogle: _isLinkingGoogle,
              isVerifyingEmail: _isVerifyingEmail,
              canEditPersonal: _canEditPersonal,
              canEditOrganization: _canEditOrganization,
              formKey: _formKey,
              displayNameController: _nameController,
              usernameController: _usernameController,
              roleController: _roleController,
              divisionController: _divisionController,
              emailController: _emailController,
              phoneController: _phoneController,
              bioController: _bioController,
              onShowQr: _auth.currentUser != null ? _showMyQrDialog : null,
              onOpenWallet: widget.onOpenWallet ??
                  () => context.push(AppRoutes.wallet),
              onLinkGoogle: _canEditPersonalProfile ? _handleLinkGoogle : null,
              onVerifyEmail:
                  _canEditPersonalProfile ? _handleVerifyEmail : null,
              onRefresh: _loadProfile,
            ),
    );
  }
}
