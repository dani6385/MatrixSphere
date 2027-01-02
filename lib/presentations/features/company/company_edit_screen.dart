import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/company_profile_appbar.dart';
import 'widgets/company_profile_body.dart';
import 'widgets/company_profile_loader.dart';

class CompanyEditScreen extends StatefulWidget {
  final CompanyProfileData initialCompany;
  final String companyPath;
  final MatrixAppSource appSource;

  const CompanyEditScreen({
    super.key,
    required this.initialCompany,
    this.companyPath = 'company_profile',
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<CompanyEditScreen> createState() => _CompanyEditScreenState();
}

class _CompanyEditScreenState extends State<CompanyEditScreen> {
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
  late final TextEditingController _visionController;
  late final TextEditingController _missionController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _radiusController;

  late CompanyProfileData _company;
  bool _isSaving = false;
  bool _isUploadingLogo = false;
  bool _isUploadingBanner = false;
  bool _isFetchingLocation = false;

  @override
  void initState() {
    super.initState();
    _company = widget.initialCompany;
    _nameController = TextEditingController(text: _company.name);
    _taglineController = TextEditingController(text: _company.tagline);
    _industryController = TextEditingController(text: _company.industry);
    _emailController = TextEditingController(text: _company.email);
    _phoneController = TextEditingController(text: _company.phone);
    _websiteController = TextEditingController(text: _company.website);
    _addressController = TextEditingController(text: _company.address);
    _aboutController = TextEditingController(text: _company.about);
    _visionController = TextEditingController(text: _company.vision);
    _missionController = TextEditingController(text: _company.mission);
    _latitudeController = TextEditingController(
      text: _company.latitude != null
          ? _company.latitude!.toStringAsFixed(6)
          : '',
    );
    _longitudeController = TextEditingController(
      text: _company.longitude != null
          ? _company.longitude!.toStringAsFixed(6)
          : '',
    );
    _radiusController = TextEditingController(
      text: _company.radiusMeters != null
          ? _company.radiusMeters.toString()
          : '',
    );

    _unifiedService.setCurrentRoute('/company-profile/edit');
    _trackScreenAndLog();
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
    if (_isFetchingLocation) return;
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
                '${result.longitude.toStringAsFixed(6)}). Jangan lupa Simpan Perubahan.'
            : 'Koordinat berhasil diambil '
                '(${result.latitude.toStringAsFixed(6)}, '
                '${result.longitude.toStringAsFixed(6)}). Jangan lupa Simpan Perubahan.',
      );
    } on StateError catch (e) {
      _showSnackBar(e.message, isError: true);
    } catch (e, st) {
      _reportTelemetryError(
        error: e,
        stackTrace: st,
        reason: 'Gagal mengambil lokasi GPS edit perusahaan',
        eventName: 'company_edit_location_failed',
      );
      _showSnackBar('Gagal mengambil lokasi GPS: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _isFetchingLocation = false);
      }
    }
  }

  void _trackScreenAndLog() {
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'company_edit_screen',
            screenClass: 'CompanyEditScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message: 'Membuka CompanyEditScreen (${widget.companyPath})',
            ),
          )
          .catchError((_) {}),
    );
  }

  void _reportTelemetryError({
    required Object error,
    required StackTrace stackTrace,
    required String reason,
    required String eventName,
    Map<String, Object?> extra = const <String, Object?>{},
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
                'screen': 'company_edit_screen',
                'company_path': widget.companyPath,
                ...extra,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'company_path': widget.companyPath,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  void _resetControllers() {
    _nameController.text = _company.name;
    _taglineController.text = _company.tagline;
    _industryController.text = _company.industry;
    _emailController.text = _company.email;
    _phoneController.text = _company.phone;
    _websiteController.text = _company.website;
    _addressController.text = _company.address;
    _aboutController.text = _company.about;
    _visionController.text = _company.vision;
    _missionController.text = _company.mission;

    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: 'company_edit_reset',
            params: <String, Object?>{'company_path': widget.companyPath},
          )
          .catchError((_) {}),
    );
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

  Future<void> _pickAndUploadMedia({required bool isBanner}) async {
    final mediaType = isBanner ? 'banner' : 'logo';
    unawaited(
      _unifiedService
          .logEvent(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            eventName: 'company_media_pick_started',
            params: <String, Object?>{
              'media_type': mediaType,
              'company_path': widget.companyPath,
            },
          )
          .catchError((_) {}),
    );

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
    if (source == null) return;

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

      await rtdbService.updateData(widget.companyPath, <String, Object?>{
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
                'company_path': widget.companyPath,
                'source': source.name,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'company_profile',
                targetId: widget.companyPath,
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
                    'Berhasil upload $mediaType perusahaan ke ${widget.companyPath}',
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
      _reportTelemetryError(
        error: e,
        stackTrace: st,
        reason: isBanner ? 'Gagal upload banner' : 'Gagal upload logo',
        eventName: 'company_media_upload_failed',
        extra: <String, Object?>{'media_type': mediaType},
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

  Future<void> _saveChanges() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      unawaited(
        _unifiedService
            .recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.warning,
              message: 'Validasi form CompanyEditScreen gagal',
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

      final updated = CompanyProfileData(
        sourcePath: widget.companyPath,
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
        logoUrl: _company.logoUrl,
        bannerUrl: _company.bannerUrl,
        latitude: lat,
        longitude: lng,
        radiusMeters: radius,
      );

      await rtdbService.updateData(widget.companyPath, <String, Object?>{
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

      if (lat != null && lng != null && widget.companyPath.startsWith('shopId/')) {
        final parts = widget.companyPath.split('/');
        if (parts.length >= 2 && parts[1].trim().isNotEmpty) {
          try {
            await rtdbService.updateData(
              'shopId/${parts[1].trim()}',
              <String, Object?>{
                'latitude': lat,
                'longitude': lng,
                'radiusMeters': ?radius,
                'updatedAt': nowIso,
              },
            );
          } catch (_) {}
        }
      }

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'company_profile_edit_saved',
              params: <String, Object?>{
                'company_path': widget.companyPath,
                'name': updated.name,
                'industry': updated.industry,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'company_profile',
                targetId: widget.companyPath,
                summary: 'Edit profil perusahaan',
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
                message: 'Simpan perubahan profil perusahaan (${updated.name})',
              ),
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      setState(() => _isSaving = false);
      Navigator.of(context).pop<CompanyProfileData>(updated);
    } catch (e, st) {
      _reportTelemetryError(
        error: e,
        stackTrace: st,
        reason: 'Gagal menyimpan edit profil perusahaan',
        eventName: 'company_profile_edit_failed',
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnackBar('Gagal menyimpan perubahan: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy =
        _isSaving || _isUploadingLogo || _isUploadingBanner || _isFetchingLocation;

    return Scaffold(
      appBar: CompanyAppBar(
        title: 'Edit Perusahaan',
        isEditing: true,
        isBusy: isBusy,
        canEdit: true,
        onToggleEdit: () {
          _resetControllers();
          Navigator.of(context).pop<CompanyProfileData?>();
        },
      ),
      body: CompanyBody(
        company: _company,
        isEditing: true,
        isUploadingLogo: _isUploadingLogo,
        isUploadingBanner: _isUploadingBanner,
        isFetchingLocation: _isFetchingLocation,
        canEdit: true,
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
        onPickLogo: () => unawaited(_pickAndUploadMedia(isBanner: false)),
        onPickBanner: () => unawaited(_pickAndUploadMedia(isBanner: true)),
        onCaptureLocation: () => unawaited(_captureCurrentLocation()),
        onRefresh: () async => _resetControllers(),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
          child: FilledButton.icon(
            onPressed: isBusy ? null : () => unawaited(_saveChanges()),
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
            label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Perubahan'),
          ),
        ),
      ),
    );
  }
}
