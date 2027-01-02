import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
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
  bool _isSaving = false;
  bool _isFetchingLocation = false;
  bool _isEditing = false;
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

  double? _parseCoord(String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text);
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

      if (!mounted) return;
      setState(() {
        _resolvedPath = _resolveWritablePath(pathUsed);
        _company = loaded;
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

  bool get _canEditCompany =>
      widget.canEdit && widget.appSource != MatrixAppSource.shopSphere;

  Future<void> _saveCompany() async {
    if (!_canEditCompany) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.warning,
              message: 'Validasi form CompanyProfileScreen gagal',
            )
            .catchError((_) {}),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final lat = _parseCoord(_latitudeController.text);
      final lng = _parseCoord(_longitudeController.text);
      final radius = _parseRadius(_radiusController.text);
      final nowIso = DateTime.now().toIso8601String();

      final updated = _company.copyWith(
        sourcePath: _resolvedPath,
        name: _nameController.text.trim(),
        tagline: _taglineController.text.trim(),
        industry: _industryController.text.trim().isEmpty
            ? 'Enterprise'
            : _industryController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        website: _websiteController.text.trim(),
        address: _addressController.text.trim(),
        about: _aboutController.text.trim(),
        vision: _visionController.text.trim(),
        mission: _missionController.text.trim(),
        latitude: lat,
        longitude: lng,
        radiusMeters: radius,
      );

      await rtdbService.updateData(_resolvedPath, <String, Object?>{
        'name': updated.name,
        'tagline': updated.tagline,
        'industry': updated.industry,
        'email': updated.email,
        'phone': updated.phone,
        'website': updated.website,
        'address': updated.address,
        'about': updated.about,
        'vision': updated.vision,
        'mission': updated.mission,
        if (updated.logoUrl != null) 'logoUrl': updated.logoUrl,
        if (updated.bannerUrl != null) 'bannerUrl': updated.bannerUrl,
        'latitude': ?lat,
        'longitude': ?lng,
        'radiusMeters': ?radius,
        'updatedAt': nowIso,
      });

      // Sinkronkan titik koordinat ke node utama `shopId/$shopId` agar fitur
      // "Toko Terdekat" di Shop Sphere langsung membaca koordinat terbaru.
      if (!widget.isMatrixWorker &&
          lat != null &&
          lng != null &&
          _resolvedPath.startsWith('shopId/')) {
        final parts = _resolvedPath.split('/');
        if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
          final shopRootPath = 'shopId/${parts[1].trim()}';
          try {
            await rtdbService.updateData(shopRootPath, <String, Object?>{
              'latitude': lat,
              'longitude': lng,
              'radiusMeters': ?radius,
              'updatedAt': nowIso,
            });
          } catch (_) {
            // Non-fatal: profil perusahaan seller tetap tersimpan.
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _company = updated;
        _isEditing = false;
        _isSaving = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'company_profile_saved',
              params: <String, Object?>{'path': _resolvedPath},
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'company_profile',
                targetId: _resolvedPath,
                summary: 'Simpan profil perusahaan',
                changes: <String, dynamic>{
                  'name': updated.name,
                  'industry': updated.industry,
                },
              ),
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message: 'Simpan profil perusahaan (${updated.name})',
              ),
            )
            .catchError((_) {}),
      );

      _showSnackBar('Profil perusahaan berhasil disimpan.');
    } catch (e, st) {
      final stack = st == StackTrace.empty ? StackTrace.current : st;
      _recordError(
        e,
        stack,
        'Gagal menyimpan profil perusahaan',
        eventName: 'company_profile_save_failed',
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan perubahan: $e', isError: true);
    }
  }

  Future<void> _openFullEditScreen() async {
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
    final isBusy = _isSaving || _isFetchingLocation;

    return Scaffold(
      appBar: CompanyAppBar(
        isEditing: _canEditCompany && _isEditing,
        isBusy: isBusy,
        canEdit: _canEditCompany && !_isLoading,
        onToggleEdit: () {
          if (!_canEditCompany) return;
          setState(() {
            if (_isEditing) _syncControllers(_company);
            _isEditing = !_isEditing;
          });
          unawaited(
            _unifiedService
                .logEvent(
                  appKey: widget.appSource.key,
                  appLabel: widget.appSource.label,
                  eventName: _isEditing
                      ? 'company_inline_edit_started'
                      : 'company_inline_edit_cancelled',
                  params: <String, Object?>{'path': _resolvedPath},
                )
                .catchError((_) {}),
          );
        },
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
              isEditing: _canEditCompany && _isEditing,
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
      bottomNavigationBar: (_canEditCompany && _isEditing)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => unawaited(_openFullEditScreen()),
                        icon: const Icon(Icons.photo_camera_outlined, size: 18),
                        label: const Text('Logo, Banner & Form'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        onPressed: isBusy
                            ? null
                            : () => unawaited(_saveCompany()),
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded),
                        label: Text(
                          _isSaving ? 'Menyimpan...' : 'Simpan Profil',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
