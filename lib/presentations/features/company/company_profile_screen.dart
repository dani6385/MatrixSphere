import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'company_edit_screen.dart';
import 'widgets/company_profile_appbar.dart';
import 'widgets/company_profile_body.dart';
import 'widgets/company_profile_loader.dart';

class CompanyProfileScreen extends StatefulWidget {
  final String companyPath;
  final String? shopId;
  final bool isMatrixWorker;
  final MatrixAppSource appSource;
  final bool canEdit;

  const CompanyProfileScreen({
    super.key,
    this.companyPath = 'company_profile',
    this.shopId,
    this.isMatrixWorker = false,
    this.appSource = MatrixAppSource.matrixSphere,
    this.canEdit = true,
  });

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends State<CompanyProfileScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _taglineController;
  late final TextEditingController _industryController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  late final TextEditingController _aboutController;
  late final TextEditingController _visionController;
  late final TextEditingController _missionController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _radiusController;

  CompanyProfileData _company = const CompanyProfileData();
  String _resolvedPath = 'company_profile';
  bool _isLoading = true;
  bool _isFetchingLocation = false;
  bool _hasEditDivisionAccess = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _resolvedPath = widget.companyPath;
    _nameController = TextEditingController();
    _taglineController = TextEditingController();
    _industryController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _websiteController = TextEditingController();
    _addressController = TextEditingController();
    _aboutController = TextEditingController();
    _visionController = TextEditingController();
    _missionController = TextEditingController();
    _latitudeController = TextEditingController();
    _longitudeController = TextEditingController();
    _radiusController = TextEditingController();

    _unifiedService.setCurrentRoute('/company-profile');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'company_profile_screen',
            screenClass: 'CompanyProfileScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message: 'Membuka CompanyProfileScreen (${widget.companyPath})',
            ),
          )
          .catchError((_) {}),
    );
    unawaited(_loadCompany());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _taglineController.dispose();
    _industryController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _websiteController.dispose();
    _addressController.dispose();
    _aboutController.dispose();
    _visionController.dispose();
    _missionController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _radiusController.dispose();
    super.dispose();
  }

  void _syncControllers(CompanyProfileData data) {
    _nameController.text = data.name;
    _taglineController.text = data.tagline;
    _industryController.text = data.industry;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _websiteController.text = data.website;
    _addressController.text = data.address;
    _aboutController.text = data.about;
    _visionController.text = data.vision;
    _missionController.text = data.mission;
    _latitudeController.text = data.latitude != null
        ? data.latitude!.toStringAsFixed(6)
        : '';
    _longitudeController.text = data.longitude != null
        ? data.longitude!.toStringAsFixed(6)
        : '';
    _radiusController.text = data.radiusMeters != null
        ? data.radiusMeters.toString()
        : '';
  }

  int? _parseRadius(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    return int.tryParse(text);
  }

  Future<void> _captureCurrentLocation() async {
    if (!_canEditCompany || _isFetchingLocation) return;

    setState(() => _isFetchingLocation = true);
    try {
      final result = await LocationService.getCurrentLocationWithAddress();

      if (!mounted) return;
      _latitudeController.text = result.latitude.toStringAsFixed(6);
      _longitudeController.text = result.longitude.toStringAsFixed(6);
      if (_radiusController.text.trim().isEmpty) {
        _radiusController.text = '100';
      }

      final resolvedAddress = (result.address ?? '').trim();
      final resolvedCity = (result.city ?? '').trim();
      String? fullAddress;
      if (resolvedAddress.isNotEmpty) {
        fullAddress = (resolvedCity.isNotEmpty &&
                !resolvedAddress.toLowerCase().contains(
                  resolvedCity.toLowerCase(),
                ))
            ? '$resolvedAddress, $resolvedCity'
            : resolvedAddress;
      } else if (resolvedCity.isNotEmpty) {
        fullAddress = resolvedCity;
      }
      if (fullAddress != null && fullAddress.isNotEmpty) {
        _addressController.text = fullAddress;
      }

      setState(() {
        _company = _company.copyWith(
          latitude: result.latitude,
          longitude: result.longitude,
          radiusMeters: _parseRadius(_radiusController.text) ?? 100,
          address: fullAddress ?? _company.address,
        );
      });
      _showSnackBar(
        result.hasAddress
            ? 'Koordinat & alamat berhasil diambil '
                '(${result.latitude.toStringAsFixed(6)}, '
                '${result.longitude.toStringAsFixed(6)}). Jangan lupa Simpan Profil.'
            : 'Koordinat berhasil diambil '
                '(${result.latitude.toStringAsFixed(6)}, '
                '${result.longitude.toStringAsFixed(6)}). Jangan lupa Simpan Profil.',
      );
    } on StateError catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal mengambil titik koordinat GPS perusahaan',
        eventName: 'company_location_capture_failed',
      );
      _showSnackBar('Gagal mengambil lokasi GPS: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isFetchingLocation = false);
      }
    }
  }

  void _recordError(
    Object error,
    StackTrace stackTrace,
    String reason, {
    String eventName = 'company_profile_error',
  }) {
    unawaited(
      _unifiedService
          .recordLog(
            app: widget.appSource,
            level: TelemetryLogLevel.error,
            message: '$reason: $error',
            error: error,
            stackTrace: stackTrace,
          )
          .then(
            (_) => _unifiedService.recordCrash(
              app: widget.appSource,
              error: error,
              stackTrace: stackTrace,
              reason: reason,
              fatal: false,
              extra: <String, dynamic>{
                'screen': 'company_profile_screen',
                'company_path': _resolvedPath,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'company_path': _resolvedPath,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  String _resolveWritablePath(String candidatePath) {
    if (candidatePath == 'attendance_config/matrix' ||
        candidatePath == 'attendance') {
      final shopId = (widget.shopId ?? matrixSessionAuth.shopId ?? '').trim();
      if (shopId.isNotEmpty && !widget.isMatrixWorker) {
        return 'shopId/$shopId/company_profile';
      }
      return 'matrix/company_profile';
    }
    return candidatePath;
  }

  Future<void> _loadCompany() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final customPath = widget.companyPath == 'company_profile'
          ? null
          : widget.companyPath;

      final verifiedShopId = (!widget.isMatrixWorker && customPath == null)
          ? await CompanyProfileLoader.resolveVerifiedSellerShopId(
              shopId: widget.shopId,
            )
          : null;
      final isVerifiedSeller = verifiedShopId != null;
      final effectiveShopId = verifiedShopId ?? widget.shopId;

      final candidatePaths = CompanyProfileLoader.buildCandidatePaths(
        shopId: effectiveShopId,
        isMatrixWorker: widget.isMatrixWorker,
        customPath: customPath,
        isVerifiedSeller: isVerifiedSeller,
      );

      final loaderData = await CompanyProfileLoader.load(
        shopId: effectiveShopId,
        isMatrixWorker: widget.isMatrixWorker,
        customPath: customPath,
        isVerifiedSeller: isVerifiedSeller,
      );

      Map<dynamic, dynamic>? raw;
      var pathUsed =
          loaderData?.sourcePath ??
          (candidatePaths.isNotEmpty
              ? candidatePaths.first
              : widget.companyPath);

      Object? lastError;

      for (final path in candidatePaths) {
        try {
          final map = await rtdbService.getMap(path);
          if (map != null && map.isNotEmpty) {
            raw = map;
            pathUsed = path;
            lastError = null;
            break;
          }
          if (path == 'company_profile' && raw == null) {
            pathUsed = path;
          }
        } catch (e) {
          lastError = e;
        }
      }

      if (raw == null && loaderData == null && lastError != null) {
        throw lastError;
      }

      final data = raw ?? const <String, dynamic>{};
      final logoUrl =
          (data['logoUrl'] ??
                  data['logo_url'] ??
                  data['logoPhotoUrl'] ??
                  data['photoUrl'] ??
                  data['photo_url'] ??
                  loaderData?.logoUrl)
              ?.toString()
              .trim();
      final bannerUrl =
          (data['bannerUrl'] ??
                  data['banner_url'] ??
                  data['coverUrl'] ??
                  data['cover_url'] ??
                  loaderData?.bannerUrl)
              ?.toString()
              .trim();

      final loaded = CompanyProfileData(
        sourcePath: pathUsed,
        name:
            (data['name'] ??
                    data['companyName'] ??
                    data['displayName'] ??
                    loaderData?.name ??
                    '')
                .toString()
                .trim(),
        tagline:
            (data['tagline'] ?? data['subtitle'] ?? loaderData?.tagline ?? '')
                .toString()
                .trim(),
        industry: (data['industry'] ?? loaderData?.industry ?? 'Enterprise')
            .toString()
            .trim(),
        email: (data['email'] ?? loaderData?.email ?? '').toString().trim(),
        phone: (data['phone'] ?? data['phoneNumber'] ?? loaderData?.phone ?? '')
            .toString()
            .trim(),
        website: (data['website'] ?? loaderData?.website ?? '')
            .toString()
            .trim(),
        address: (data['address'] ?? loaderData?.address ?? '')
            .toString()
            .trim(),
        about: (data['about'] ?? data['description'] ?? loaderData?.about ?? '')
            .toString()
            .trim(),
        vision: (data['vision'] ?? data['visi'] ?? loaderData?.vision ?? '')
            .toString()
            .trim(),
        mission: (data['mission'] ?? data['misi'] ?? loaderData?.mission ?? '')
            .toString()
            .trim(),
        logoUrl: (logoUrl != null && logoUrl.isNotEmpty) ? logoUrl : null,
        bannerUrl: (bannerUrl != null && bannerUrl.isNotEmpty)
            ? bannerUrl
            : null,
        latitude: loaderData?.latitude,
        longitude: loaderData?.longitude,
        radiusMeters: loaderData?.radiusMeters,
        active: loaderData?.active ?? true,
      );

      final canEditByRole = await _checkEditAccess(_resolveWritablePath(pathUsed));

      if (!mounted) return;
      setState(() {
        _resolvedPath = _resolveWritablePath(pathUsed);
        _company = loaded;
        _hasEditDivisionAccess = canEditByRole;
        _syncControllers(loaded);
        _isLoading = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'company_profile_loaded',
              params: <String, Object?>{
                'company_path': pathUsed,
                'writable_path': _resolvedPath,
                'source_path': loaderData?.sourcePath ?? pathUsed,
              },
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      final stack = st == StackTrace.empty ? StackTrace.current : st;
      _recordError(
        e,
        stack,
        'Gagal memuat profil perusahaan',
        eventName: 'company_profile_load_failed',
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil perusahaan: $e';
      });
    }
  }

  Future<bool> _checkEditAccess(String writablePath) async {
    if (!widget.canEdit || widget.appSource == MatrixAppSource.shopSphere) {
      return false;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
    if (uid.isEmpty) return false;

    try {
      if (widget.appSource == MatrixAppSource.matrixSphere ||
          widget.isMatrixWorker) {
        // Matrix Sphere: hanya Divisi 19 (Owner) yang berhak mengedit profil perusahaan.
        return await hasDivisionAccess(DivisionAccess.owner, uid: uid);
      }

      if (widget.appSource == MatrixAppSource.sellerSphere &&
          writablePath.startsWith('shopId/')) {
        final parts = writablePath.split('/');
        if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
          final targetShopId = parts[1].trim();
          final shopMap = await rtdbService
              .getMap('shopId/$targetShopId')
              .catchError((_) => null);
          final ownerUid = (shopMap?['ownerId'] ?? shopMap?['ownerUid'] ?? '')
              .toString()
              .trim();
          if (ownerUid == uid) return true;

          final access = await rtdbService
              .getMap('uid_access/$uid')
              .catchError((_) => null);
          final owned = access?['ownedShops'];
          return owned is Map && owned[targetShopId] == true;
        }
      }
    } catch (_) {}
    return false;
  }

  bool get _canEditCompany =>
      widget.canEdit &&
      widget.appSource != MatrixAppSource.shopSphere &&
      _hasEditDivisionAccess;

  Future<void> _openEditScreen() async {
    if (!_canEditCompany) return;
    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: 'company_full_edit_opened',
            params: <String, Object?>{'path': _resolvedPath},
          )
          .catchError((_) {}),
    );

    final result = await Navigator.of(context).push<CompanyProfileData>(
      MaterialPageRoute<CompanyProfileData>(
        builder: (_) => CompanyEditScreen(
          initialCompany: _company,
          companyPath: _resolvedPath,
          appSource: widget.appSource,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        _company = result;
        _syncControllers(result);
      });
    }
  }

  Future<void> _exportTelemetry() async {
    try {
      final logs = await _unifiedService
          .watchLogs(filterApp: widget.appSource, limit: 30)
          .first;
      final payload = <String, dynamic>{
        'screen': 'company_profile_screen',
        'appKey': widget.appSource.key,
        'companyPath': _resolvedPath,
        'logs': logs.map((e) => e.toMap()).toList(),
      };
      final savedPath = await downloadTelemetryFile(
        fileName: 'company_profile_telemetry.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'company_telemetry_exported',
              params: <String, Object?>{'path': _resolvedPath},
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message: 'Ekspor telemetri profil perusahaan ke $savedPath',
              ),
            )
            .catchError((_) {}),
      );

      _showSnackBar('Telemetri disimpan: $savedPath');
    } catch (e, st) {
      final stack = st == StackTrace.empty ? StackTrace.current : st;
      _recordError(
        e,
        stack,
        'Gagal ekspor telemetri profil perusahaan',
        eventName: 'company_telemetry_export_failed',
      );
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isFetchingLocation;

    return Scaffold(
      appBar: CompanyAppBar(
        isEditing: false,
        isBusy: isBusy,
        canEdit: _canEditCompany && !_isLoading,
        onToggleEdit: () => unawaited(_openEditScreen()),
        onRefresh: () => unawaited(_loadCompany()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => unawaited(_loadCompany()),
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : CompanyBody(
              company: _company,
              isEditing: false,
              isFetchingLocation: _isFetchingLocation,
              canEdit: _canEditCompany,
              formKey: _formKey,
              nameController: _nameController,
              taglineController: _taglineController,
              industryController: _industryController,
              emailController: _emailController,
              phoneController: _phoneController,
              websiteController: _websiteController,
              addressController: _addressController,
              aboutController: _aboutController,
              visionController: _visionController,
              missionController: _missionController,
              latitudeController: _latitudeController,
              longitudeController: _longitudeController,
              radiusController: _radiusController,
              onCaptureLocation: () => unawaited(_captureCurrentLocation()),
              onRefresh: _loadCompany,
            ),
      bottomNavigationBar: null,
    );
  }
}
