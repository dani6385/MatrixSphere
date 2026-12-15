import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_services/shared_services.dart';
import 'company_edit_screen.dart';
import 'widgets/company_profile_model.dart';

class CompanyProfileScreen extends StatefulWidget {
  final String rtdbPath;
  final MatrixAppSource appSource;
  final bool canEdit;

  const CompanyProfileScreen({
    super.key,
    this.rtdbPath = 'company',
    this.appSource = MatrixAppSource.matrixSphere,
    this.canEdit = true,
  });

  @override
  State<CompanyProfileScreen> createState() => _CompanyProfileScreenState();
}

class _CompanyProfileScreenState extends State<CompanyProfileScreen> {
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

  CompanyProfileModel _profile = const CompanyProfileModel();
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploadingBanner = false;
  bool _isUploadingLogo = false;
  bool _isEditing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _taglineController = TextEditingController();
    _emailController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _websiteController = TextEditingController();
    _descriptionController = TextEditingController();

    _logScreenView();
    _loadCompanyProfile();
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
        screenName: 'company_profile_screen',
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

  void _syncControllers(CompanyProfileModel data) {
    _nameController.text = data.name;
    _taglineController.text = data.tagline;
    _emailController.text = data.email;
    _phoneController.text = data.phone;
    _addressController.text = data.address;
    _websiteController.text = data.website;
    _descriptionController.text = data.description;
  }

  Future<void> _loadCompanyProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final mapData = await _rtdbService.getMap(widget.rtdbPath);
      final loaded = CompanyProfileModel.fromMap(
        mapData ?? const <String, dynamic>{},
      );

      if (!mounted) return;
      setState(() {
        _profile = loaded;
        _syncControllers(loaded);
        _isLoading = false;
      });
    } catch (e, st) {
      await _recordError(e, st, 'Gagal memuat profil perusahaan dari RTDB');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil perusahaan: $e';
      });
    }
  }

  Future<String?> _uploadToImgbb(File file) async {
    // Sesuaikan dengan nama method pada ImgbbService di project kamu jika berbeda.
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
    ImageSource source = ImageSource.gallery,
  }) async {
    if (!widget.canEdit) return;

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
        throw Exception('URL gambar hasil unggahan ImgBB kosong');
      }

      final cleanUrl = uploadedUrl.trim();
      final fieldKey = isBanner ? 'banner_url' : 'logo_url';

      await _rtdbService.updateData(widget.rtdbPath, <String, Object?>{
        fieldKey: cleanUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;
      setState(() {
        _profile = isBanner
            ? _profile.copyWith(bannerUrl: cleanUrl)
            : _profile.copyWith(logoUrl: cleanUrl);
      });

      await _analyticsService.logEvent(
        appKey: widget.appSource.key,
        appLabel: widget.appSource.label,
        eventName: isBanner ? 'company_banner_updated' : 'company_logo_updated',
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
            ? 'Gagal upload banner perusahaan'
            : 'Gagal upload logo perusahaan',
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
    if (!widget.canEdit) return;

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

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);

    try {
      final updated = _profile.copyWith(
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
        eventName: 'company_profile_saved',
        params: <String, Object?>{
          'rtdb_path': widget.rtdbPath,
          'uid': _rtdbService.currentUid ?? 'anonymous',
        },
      );

      if (!mounted) return;
      setState(() {
        _profile = updated;
        _isEditing = false;
        _isSaving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil perusahaan berhasil disimpan')),
      );
    } catch (e, st) {
      await _recordError(e, st, 'Gagal menyimpan profil perusahaan');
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

  Future<void> _openEditProfileScreen() async {
    if (!widget.canEdit) return;

    final updatedProfile = await Navigator.of(context)
        .push<CompanyProfileModel>(
          MaterialPageRoute(
            builder: (_) => CompanyEditProfileScreen(
              initialProfile: _profile,
              rtdbPath: widget.rtdbPath,
              appSource: widget.appSource,
            ),
          ),
        );

    if (updatedProfile != null && mounted) {
      setState(() {
        _profile = updatedProfile;
        _syncControllers(updatedProfile);
      });
    }
  }
  /*Future<void> _exportTelemetryDiagnostics() async {
    try {
      final snapshot = await _appTelemetryService
          .watchLogs(filterApp: widget.appSource, limit: 50)
          .first;
      await TelemetryDownloadHelper.downloadJson(
        fileName: 'company_profile_telemetry.json',
        payload: <String, dynamic>{
          'appKey': widget.appSource.key,
          'appLabel': widget.appSource.label,
          'companyPath': widget.rtdbPath,
          'logs': snapshot.map((item) => item.toMap()).toList(),
        },
      );
    } catch (e, st) {
      await _recordError(e, st, 'Gagal mengunduh diagnostik telemetri');
    }
  }*/

  /*void _openCrashReportSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => CrashReportsWidget(initialAppKey: widget.appSource.key),
    );
  }*/

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUploadingAny = _isUploadingBanner || _isUploadingLogo;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profil Perusahaan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (widget.canEdit && !_isLoading)
            IconButton(
              icon: const Icon(Icons.edit_rounded),
              tooltip: 'Edit Profil',
              onPressed: (_isSaving || isUploadingAny)
                  ? null
                  : _openEditProfileScreen,
            ),
          if (widget.canEdit && !_isLoading)
            IconButton(
              icon: Icon(_isEditing ? Icons.close_rounded : Icons.edit_rounded),
              tooltip: _isEditing ? 'Batal Edit' : 'Edit Profil',
              onPressed: (_isSaving || isUploadingAny)
                  ? null
                  : () {
                      setState(() {
                        if (_isEditing) {
                          _syncControllers(_profile);
                        }
                        _isEditing = !_isEditing;
                      });
                    },
            ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'refresh') {
                _loadCompanyProfile();
              } else if (value == 'crash_reports') {
                //_openCrashReportSheet();
              } else if (value == 'telemetry') {
                //_exportTelemetryDiagnostics();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'refresh',
                child: ListTile(
                  leading: Icon(Icons.refresh_rounded),
                  title: Text('Muat Ulang'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'crash_reports',
                child: ListTile(
                  leading: Icon(Icons.bug_report_outlined),
                  title: Text('Laporan Crash'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              PopupMenuItem(
                value: 'telemetry',
                child: ListTile(
                  leading: Icon(Icons.download_rounded),
                  title: Text('Unduh Telemetri'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? _buildErrorView(theme)
          : RefreshIndicator(
              onRefresh: _loadCompanyProfile,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBannerAndLogoHeader(theme),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _isEditing
                          ? _buildEditForm(theme)
                          : _buildReadOnlyDetails(theme),
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: _isEditing
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _saveProfile,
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
            )
          : null,
    );
  }

  Widget _buildErrorView(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 12),
            Text(
              _errorMessage ?? 'Terjadi kesalahan',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _loadCompanyProfile,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBannerAndLogoHeader(ThemeData theme) {
    final colorScheme = theme.colorScheme;
    final hasBanner =
        _profile.bannerUrl != null && _profile.bannerUrl!.isNotEmpty;
    final hasLogo = _profile.logoUrl != null && _profile.logoUrl!.isNotEmpty;

    return SizedBox(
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
                    _profile.bannerUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _bannerFallback(colorScheme),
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
                if (widget.canEdit)
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FilledButton.tonalIcon(
                      onPressed: _isUploadingBanner
                          ? null
                          : () => _showImageSourceSheet(isBanner: true),
                      icon: _isUploadingBanner
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.camera_alt_outlined, size: 18),
                      label: Text(
                        _isUploadingBanner ? 'Mengunggah...' : 'Ganti Banner',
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
                    border: Border.all(color: colorScheme.surface, width: 4),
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
                          _profile.logoUrl!,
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
                if (widget.canEdit)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Material(
                      color: colorScheme.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isUploadingLogo
                            ? null
                            : () => _showImageSourceSheet(isBanner: false),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: _isUploadingLogo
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

  Widget _buildReadOnlyDetails(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _profile.name.isNotEmpty
              ? _profile.name
              : 'Nama Perusahaan Belum Diatur',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (_profile.tagline.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            _profile.tagline,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (_profile.description.isNotEmpty) ...[
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                _profile.description,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _InfoSectionCard(
          items: [
            _InfoRowItem(
              icon: Icons.email_outlined,
              label: 'Email Perusahaan',
              value: _profile.email.isNotEmpty ? _profile.email : '-',
            ),
            _InfoRowItem(
              icon: Icons.phone_outlined,
              label: 'Nomor Telepon',
              value: _profile.phone.isNotEmpty ? _profile.phone : '-',
            ),
            _InfoRowItem(
              icon: Icons.language_rounded,
              label: 'Website',
              value: _profile.website.isNotEmpty ? _profile.website : '-',
            ),
            _InfoRowItem(
              icon: Icons.location_on_outlined,
              label: 'Alamat Kantor',
              value: _profile.address.isNotEmpty ? _profile.address : '-',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEditForm(ThemeData theme) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _nameController,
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
            controller: _taglineController,
            decoration: const InputDecoration(
              labelText: 'Tagline / Bidang Usaha',
              prefixIcon: Icon(Icons.short_text_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'Email Perusahaan',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Nomor Telepon',
              prefixIcon: Icon(Icons.phone_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _websiteController,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Website',
              prefixIcon: Icon(Icons.language_rounded),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _addressController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat Kantor',
              prefixIcon: Icon(Icons.location_on_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi Singkat',
              prefixIcon: Icon(Icons.description_outlined),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRowItem {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRowItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}

class _InfoSectionCard extends StatelessWidget {
  final List<_InfoRowItem> items;

  const _InfoSectionCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, _) => Divider(
          height: 1,
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return ListTile(
            leading: Icon(item.icon, color: theme.colorScheme.primary),
            title: Text(
              item.label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            subtitle: Text(
              item.value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          );
        },
      ),
    );
  }
}
