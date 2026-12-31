import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';

import 'company_edit_screen.dart';
import 'widgets/company_appbar.dart';
import 'widgets/company_body.dart';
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
  final ImagePickerService _imagePickerService = imagePickerService;
  final ImgbbService _imgbbService = imgbbService;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _taglineController;
  late final TextEditingController _industryController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _websiteController;
  late final TextEditingController _addressController;
  late final TextEditingController _aboutController;

  CompanyProfileData _company = const CompanyProfileData();
  String _resolvedPath = 'company_profile';
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isUploadingBanner = false;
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

  Future<String?> _uploadXFileToImgbb(
    XFile xFile, {
    required String fileName,
  }) async {
    final ImgbbUploadResult result = await _imgbbService.uploadXFile(
      xFile,
      fileName: fileName,
    );
    final url = result.displayUrl.trim().isNotEmpty
        ? result.displayUrl.trim()
        : result.url.trim();
    return url.isEmpty ? null : url;
  }

  bool get _canEditCompany =>
      widget.canEdit && widget.appSource != MatrixAppSource.shopSphere;

  Future<void> _pickAndUploadMedia({required bool isBanner}) async {
    if (!_canEditCompany ||
        _isSaving ||
        _isUploadingLogo ||
        _isUploadingBanner) {
      return;
    }
    final mediaType = isBanner ? 'banner' : 'logo';

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil Foto Kamera'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingLogo = true;
      }
    });

    try {
      final XFile? pickedFile = await _imagePickerService.pickSingleXFile(
        source: source,
        imageQuality: 85,
        maxWidth: isBanner ? 1600 : 900,
        maxHeight: isBanner ? 900 : 900,
      );
      if (pickedFile == null) return;

      final fileName =
          'company_${mediaType}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final uploadedUrl = await _uploadXFileToImgbb(
        pickedFile,
        fileName: fileName,
      );
      if (uploadedUrl == null || uploadedUrl.trim().isEmpty) {
        throw Exception('URL hasil unggahan ImgBB kosong');
      }

      final cleanUrl = uploadedUrl.trim();
      final fieldKey = isBanner ? 'bannerUrl' : 'logoUrl';

      await rtdbService.updateData(_resolvedPath, <String, Object?>{
        fieldKey: cleanUrl,
        'updatedAt': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;
      setState(() {
        _company = _company.copyWith(
          logoUrl: isBanner ? _company.logoUrl : cleanUrl,
          bannerUrl: isBanner ? cleanUrl : _company.bannerUrl,
        );
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: isBanner
                  ? 'company_banner_updated'
                  : 'company_logo_updated',
              params: <String, Object?>{
                'path': _resolvedPath,
                'source': source.name,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'company_profile',
                targetId: _resolvedPath,
                summary: isBanner
                    ? 'Update banner perusahaan'
                    : 'Update logo perusahaan',
                changes: <String, dynamic>{fieldKey: cleanUrl},
              ),
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message:
                    'Berhasil upload $mediaType perusahaan ke $_resolvedPath',
              ),
            )
            .catchError((_) {}),
      );

      _showSnackBar(
        isBanner
            ? 'Banner perusahaan diperbarui.'
            : 'Logo perusahaan diperbarui.',
      );
    } catch (e, st) {
      final stack = st == StackTrace.empty ? StackTrace.current : st;
      _recordError(
        e,
        stack,
        isBanner
            ? 'Gagal upload banner perusahaan'
            : 'Gagal upload logo perusahaan',
        eventName: 'company_media_upload_failed',
      );
      _showSnackBar('Gagal mengunggah gambar: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          if (isBanner) {
            _isUploadingBanner = false;
          } else {
            _isUploadingLogo = false;
          }
        });
      }
    }
  }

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
        if (updated.logoUrl != null) 'logoUrl': updated.logoUrl,
        if (updated.bannerUrl != null) 'bannerUrl': updated.bannerUrl,
        'updatedAt': DateTime.now().toIso8601String(),
      });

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isSaving || _isUploadingLogo || _isUploadingBanner;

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
              isUploadingLogo: _isUploadingLogo,
              isUploadingBanner: _isUploadingBanner,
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
              onPickLogo: () => unawaited(_pickAndUploadMedia(isBanner: false)),
              onPickBanner: () =>
                  unawaited(_pickAndUploadMedia(isBanner: true)),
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
                        icon: const Icon(Icons.open_in_new_rounded),
                        label: const Text('Form Penuh'),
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
