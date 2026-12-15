import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/company_profile_model.dart';

class CompanyEditProfileScreen extends StatefulWidget {
  final CompanyProfileModel? initialProfile;
  final String rtdbPath;
  final MatrixAppSource appSource;

  const CompanyEditProfileScreen({
    super.key,
    this.initialProfile,
    this.rtdbPath = 'company',
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<CompanyEditProfileScreen> createState() =>
      _CompanyEditProfileScreenState();
}

class _CompanyEditProfileScreenState extends State<CompanyEditProfileScreen> {
  final RtdbService _rtdbService = rtdbService;
  final AnalyticsService _analyticsService = analyticsService;
  final CrashlyticsService _crashlyticsService = crashlyticsService;
  final AppTelemetryService _appTelemetryService = AppTelemetryService.instance;
  final ImagePickerService _imagePickerService = imagePickerService;
  final ImgbbService _imgbbService = ImgbbService();

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _taglineController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _websiteController;
  late final TextEditingController _descriptionController;

  late CompanyProfileModel _draftProfile;
  bool _isLoadingInitial = false;
  bool _isSaving = false;
  bool _isUploadingBanner = false;
  bool _isUploadingLogo = false;
  bool _hasUnsavedChanges = false;

  @override
  void initState() {
    super.initState();
    _draftProfile = widget.initialProfile ?? const CompanyProfileModel();

    _nameController = TextEditingController(text: _draftProfile.name);
    _taglineController = TextEditingController(text: _draftProfile.tagline);
    _emailController = TextEditingController(text: _draftProfile.email);
    _phoneController = TextEditingController(text: _draftProfile.phone);
    _addressController = TextEditingController(text: _draftProfile.address);
    _websiteController = TextEditingController(text: _draftProfile.website);
    _descriptionController = TextEditingController(
      text: _draftProfile.description,
    );

    _attachChangeListeners();
    _logScreenView();

    if (widget.initialProfile == null) {
      _loadFromRtdb();
    }
  }

  void _attachChangeListeners() {
    for (final controller in [
      _nameController,
      _taglineController,
      _emailController,
      _phoneController,
      _addressController,
      _websiteController,
      _descriptionController,
    ]) {
      controller.addListener(_markDirty);
    }
  }

  void _markDirty() {
    if (!_hasUnsavedChanges && mounted) {
      setState(() => _hasUnsavedChanges = true);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _taglineController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _websiteController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _logScreenView() async {
    try {
      await _analyticsService.logScreenView(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        screenName: 'company_edit_profile_screen',
      );
    } catch (_) {}
  }

  Future<void> _recordError(
    Object error,
    StackTrace stackTrace,
    String reason,
  ) async {
    try {
      await _appTelemetryService.recordCrash(
        app: widget.appSource,
        error: error,
        stackTrace: stackTrace,
        reason: reason,
        fatal: false,
      );
      await _crashlyticsService.recordError(
        error,
        stackTrace,
        reason: reason,
        fatal: false,
      );
    } catch (_) {}
  }

  void _applyProfileToControllers(CompanyProfileModel data) {
    _nameController.text = data.name;
    _taglineController.text = data.tagline;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _addressController.text = data.address;
    _websiteController.text = data.website;
    _descriptionController.text = data.description;
  }

  Future<void> _loadFromRtdb() async {
    setState(() => _isLoadingInitial = true);
    try {
      final mapData = await _rtdbService.getMap(widget.rtdbPath);
      final loaded = CompanyProfileModel.fromMap(
        mapData ?? const <String, dynamic>{},
      );
      if (!mounted) return;
      setState(() {
        _draftProfile = loaded;
        _applyProfileToControllers(loaded);
        _hasUnsavedChanges = false;
        _isLoadingInitial = false;
      });
    } catch (e, st) {
      await _recordError(
        e,
        st,
        'Gagal memuat data awal edit profil perusahaan',
      );
      if (!mounted) return;
      setState(() => _isLoadingInitial = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat data profil: $e')));
    }
  }

  Future<String?> _uploadToImgbb(File file) async {
    final dynamic service = _imgbbService;
    final dynamic result = await service.uploadImage(file);
    if (result is String) return result;
    if (result is Map && result['url'] != null) {
      return result['url'].toString();
    }
    try {
      return result?.url?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> _pickAndUploadImage({
    required bool isBanner,
    required ImageSource source,
  }) async {
    setState(() {
      if (isBanner) {
        _isUploadingBanner = true;
      } else {
        _isUploadingLogo = true;
      }
    });

    try {
      final File? pickedFile = await _imagePickerService.pickSingleImage(
        source: source,
        imageQuality: 85,
        maxWidth: isBanner ? 1600 : 800,
        maxHeight: isBanner ? 900 : 800,
      );
      if (pickedFile == null) return;

      final uploadedUrl = await _uploadToImgbb(pickedFile);
      if (uploadedUrl == null || uploadedUrl.trim().isEmpty) {
        throw Exception('URL hasil unggahan ImgBB kosong');
      }

      final cleanUrl = uploadedUrl.trim();
      final fieldKey = isBanner ? 'banner_url' : 'logo_url';

      await _rtdbService.updateData(widget.rtdbPath, <String, Object?>{
        fieldKey: cleanUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;
      setState(() {
        _draftProfile = isBanner
            ? _draftProfile.copyWith(bannerUrl: cleanUrl)
            : _draftProfile.copyWith(logoUrl: cleanUrl);
      });

      await _analyticsService.logEvent(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        eventName: isBanner
            ? 'company_edit_banner_updated'
            : 'company_edit_logo_updated',
        params: <String, Object?>{
          'rtdb_path': widget.rtdbPath,
          'uid': _rtdbService.currentUid ?? 'anonymous',
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBanner
                ? 'Banner perusahaan berhasil diperbarui'
                : 'Logo perusahaan berhasil diperbarui',
          ),
        ),
      );
    } catch (e, st) {
      await _recordError(
        e,
        st,
        isBanner
            ? 'Gagal upload banner pada edit profil'
            : 'Gagal upload logo pada edit profil',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengunggah gambar: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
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

  Future<void> _showImageSourceSheet({required bool isBanner}) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUploadImage(
                  isBanner: isBanner,
                  source: ImageSource.gallery,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil Foto Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickAndUploadImage(
                  isBanner: isBanner,
                  source: ImageSource.camera,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveChanges() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final updated = _draftProfile.copyWith(
        name: _nameController.text.trim(),
        tagline: _taglineController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        address: _addressController.text.trim(),
        website: _websiteController.text.trim(),
        description: _descriptionController.text.trim(),
      );

      await _rtdbService.updateData(widget.rtdbPath, updated.toMap());

      await _analyticsService.logEvent(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        eventName: 'company_edit_profile_saved',
        params: <String, Object?>{
          'rtdb_path': widget.rtdbPath,
          'uid': _rtdbService.currentUid ?? 'anonymous',
        },
      );

      if (!mounted) return;
      setState(() {
        _draftProfile = updated;
        _hasUnsavedChanges = false;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perubahan profil perusahaan disimpan')),
      );
      Navigator.of(context).pop(updated);
    } catch (e, st) {
      await _recordError(e, st, 'Gagal menyimpan perubahan edit profil');
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan perubahan: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _exportTelemetry() async {
    try {
      final logs = await _appTelemetryService
          .watchLogs(filterApp: widget.appSource, limit: 30)
          .first;
      final payload = <String, dynamic>{
        'screen': 'company_edit_profile_screen',
        'appKey': widget.appSource.key,
        'rtdbPath': widget.rtdbPath,
        'logs': logs.map((e) => e.toMap()).toList(),
      };
      final savedPath = await downloadTelemetryFile(
        fileName: 'company_edit_profile_telemetry.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Telemetri disimpan: $savedPath')));
    } catch (e, st) {
      await _recordError(e, st, 'Gagal ekspor telemetri edit profil');
    }
  }

  Future<bool> _confirmDiscardIfNeeded() async {
    if (!_hasUnsavedChanges || _isSaving) return true;
    final shouldDiscard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Buang Perubahan?'),
        content: const Text(
          'Perubahan teks yang belum disimpan akan hilang. Yakin ingin keluar?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    return shouldDiscard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final busy = _isSaving || _isUploadingBanner || _isUploadingLogo;

    return PopScope(
      canPop: !_hasUnsavedChanges || _isSaving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final allow = await _confirmDiscardIfNeeded();
        if (allow && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Edit Profil Perusahaan',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Unduh Telemetri',
              onPressed: busy ? null : _exportTelemetry,
            ),
          ],
        ),
        body: _isLoadingInitial
            ? const Center(child: CircularProgressIndicator())
            : CompanyEditProfileBody(
                formKey: _formKey,
                profile: _draftProfile,
                nameController: _nameController,
                taglineController: _taglineController,
                emailController: _emailController,
                phoneController: _phoneController,
                addressController: _addressController,
                websiteController: _websiteController,
                descriptionController: _descriptionController,
                isUploadingBanner: _isUploadingBanner,
                isUploadingLogo: _isUploadingLogo,
                onPickBanner: () => _showImageSourceSheet(isBanner: true),
                onPickLogo: () => _showImageSourceSheet(isBanner: false),
              ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: FilledButton.icon(
              onPressed: busy ? null : _saveChanges,
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_isSaving ? 'Menyimpan...' : 'Simpan Profil'),
            ),
          ),
        ),
      ),
    );
  }
}

class CompanyEditProfileBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final CompanyProfileModel profile;
  final TextEditingController nameController;
  final TextEditingController taglineController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController websiteController;
  final TextEditingController descriptionController;
  final bool isUploadingBanner;
  final bool isUploadingLogo;
  final VoidCallback onPickBanner;
  final VoidCallback onPickLogo;

  const CompanyEditProfileBody({
    super.key,
    required this.formKey,
    required this.profile,
    required this.nameController,
    required this.taglineController,
    required this.emailController,
    required this.phoneController,
    required this.addressController,
    required this.websiteController,
    required this.descriptionController,
    required this.isUploadingBanner,
    required this.isUploadingLogo,
    required this.onPickBanner,
    required this.onPickLogo,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasBanner =
        profile.bannerUrl != null && profile.bannerUrl!.isNotEmpty;
    final hasLogo = profile.logoUrl != null && profile.logoUrl!.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 230,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasBanner)
                        Image.network(
                          profile.bannerUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _bannerFallback(colorScheme),
                        )
                      else
                        _bannerFallback(colorScheme),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.15),
                              Colors.black.withValues(alpha: 0.55),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: FilledButton.tonalIcon(
                          onPressed: isUploadingBanner ? null : onPickBanner,
                          icon: isUploadingBanner
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.camera_alt_outlined, size: 18),
                          label: Text(
                            isUploadingBanner ? 'Mengunggah...' : 'Ubah Banner',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 16,
                  bottom: 0,
                  child: Stack(
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: colorScheme.surface,
                            width: 4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasLogo
                            ? Image.network(
                                profile.logoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => Icon(
                                  Icons.business_rounded,
                                  size: 40,
                                  color: colorScheme.primary,
                                ),
                              )
                            : Container(
                                color: colorScheme.primaryContainer,
                                child: Icon(
                                  Icons.business_rounded,
                                  size: 40,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Material(
                          color: colorScheme.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: isUploadingLogo ? null : onPickLogo,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: isUploadingLogo
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.edit_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: nameController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Nama Perusahaan',
                      prefixIcon: Icon(Icons.business_rounded),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) => (val == null || val.trim().isEmpty)
                        ? 'Nama perusahaan wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: taglineController,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Tagline / Bidang Usaha',
                      prefixIcon: Icon(Icons.short_text_rounded),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Perusahaan',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final trimmed = val?.trim() ?? '';
                      if (trimmed.isEmpty) return null;
                      final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
                      return emailRegex.hasMatch(trimmed)
                          ? null
                          : 'Format email tidak valid';
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor Telepon',
                      prefixIcon: Icon(Icons.phone_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: websiteController,
                    textInputAction: TextInputAction.next,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'Website',
                      prefixIcon: Icon(Icons.language_rounded),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: addressController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Kantor',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi Singkat',
                      prefixIcon: Icon(Icons.description_outlined),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerFallback(ColorScheme colorScheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.primary, colorScheme.tertiary],
        ),
      ),
    );
  }
}
