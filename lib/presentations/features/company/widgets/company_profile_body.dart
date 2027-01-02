import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'company_profile_loader.dart';

class CompanyBody extends StatelessWidget {
  final CompanyProfileData company;
  final bool isEditing;
  final bool isUploadingLogo;
  final bool isUploadingBanner;
  final bool isFetchingLocation;
  final bool canEdit;
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController taglineController;
  final TextEditingController industryController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController websiteController;
  final TextEditingController addressController;
  final TextEditingController aboutController;
  final TextEditingController? visionController;
  final TextEditingController? missionController;
  final TextEditingController? latitudeController;
  final TextEditingController? longitudeController;
  final TextEditingController? radiusController;
  final VoidCallback? onPickLogo;
  final VoidCallback? onPickBanner;
  final VoidCallback? onCaptureLocation;
  final Future<void> Function() onRefresh;

  const CompanyBody({
    super.key,
    required this.company,
    required this.isEditing,
    this.isUploadingLogo = false,
    this.isUploadingBanner = false,
    this.isFetchingLocation = false,
    required this.canEdit,
    required this.formKey,
    required this.nameController,
    required this.taglineController,
    required this.industryController,
    required this.emailController,
    required this.phoneController,
    required this.websiteController,
    required this.addressController,
    required this.aboutController,
    this.visionController,
    this.missionController,
    this.latitudeController,
    this.longitudeController,
    this.radiusController,
    this.onPickLogo,
    this.onPickBanner,
    this.onCaptureLocation,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bannerUrl = company.bannerUrl?.trim() ?? '';
    final logoUrl = company.logoUrl?.trim() ?? '';
    final hasBanner = bannerUrl.isNotEmpty;
    final hasLogo = logoUrl.isNotEmpty;
    final isBusy = isUploadingLogo || isUploadingBanner;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: (isEditing ? 104 : 36) + bottomInset),
        children: [
          SizedBox(
            height: 248,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 184,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colorScheme.primary, colorScheme.tertiary],
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (hasBanner)
                        Image.network(
                          bannerUrl,
                          key: ValueKey('banner_$bannerUrl'),
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.14),
                              Colors.black.withValues(alpha: 0.62),
                            ],
                          ),
                        ),
                      ),
                      if (canEdit && isEditing && onPickBanner != null)
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: isBusy ? null : onPickBanner,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (isUploadingBanner)
                                      const SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    else
                                      const Icon(
                                        Icons.panorama_outlined,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    const SizedBox(width: 6),
                                    Text(
                                      isUploadingBanner
                                          ? 'Mengunggah...'
                                          : 'Ganti Banner',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Positioned(
                  left: 20,
                  bottom: 0,
                  child: Stack(
                    children: [
                      Container(
                        width: 108,
                        height: 108,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.surface,
                          border: Border.all(
                            color: colorScheme.surface,
                            width: 4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.16),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: hasLogo
                            ? Image.network(
                                logoUrl,
                                key: ValueKey('logo_$logoUrl'),
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
                                errorBuilder: (_, _, _) =>
                                    _logoFallback(colorScheme),
                              )
                            : _logoFallback(colorScheme),
                      ),
                      if (canEdit && isEditing && onPickLogo != null)
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Material(
                            color: colorScheme.primary,
                            shape: const CircleBorder(),
                            elevation: 3,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isBusy ? null : onPickLogo,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: isUploadingLogo
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 16,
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
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  company.name.isNotEmpty ? company.name : 'Matrix Sphere',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if (company.tagline.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    company.tagline,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _PillBadge(
                      icon: Icons.apartment_rounded,
                      label: company.industry.isNotEmpty
                          ? company.industry
                          : 'Enterprise',
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isEditing)
                  _CompanyProfileForm(
                    formKey: formKey,
                    nameController: nameController,
                    taglineController: taglineController,
                    industryController: industryController,
                    emailController: emailController,
                    phoneController: phoneController,
                    websiteController: websiteController,
                    addressController: addressController,
                    aboutController: aboutController,
                    visionController: visionController,
                    missionController: missionController,
                    latitudeController: latitudeController,
                    longitudeController: longitudeController,
                    radiusController: radiusController,
                    isFetchingLocation: isFetchingLocation,
                    onCaptureLocation: onCaptureLocation,
                    enabled: !isBusy,
                  )
                else
                  _ReadOnlyCompanySection(company: company),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoFallback(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.primaryContainer,
      child: Icon(
        Icons.hub_rounded,
        size: 46,
        color: colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final IconData icon;
  final String label;

  const _PillBadge({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorScheme.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: colorScheme.onSecondaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CompanyProfileForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController taglineController;
  final TextEditingController industryController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController websiteController;
  final TextEditingController addressController;
  final TextEditingController aboutController;
  final TextEditingController? visionController;
  final TextEditingController? missionController;
  final TextEditingController? latitudeController;
  final TextEditingController? longitudeController;
  final TextEditingController? radiusController;
  final bool isFetchingLocation;
  final VoidCallback? onCaptureLocation;
  final bool enabled;

  const _CompanyProfileForm({
    required this.formKey,
    required this.nameController,
    required this.taglineController,
    required this.industryController,
    required this.emailController,
    required this.phoneController,
    required this.websiteController,
    required this.addressController,
    required this.aboutController,
    this.visionController,
    this.missionController,
    this.latitudeController,
    this.longitudeController,
    this.radiusController,
    this.isFetchingLocation = false,
    this.onCaptureLocation,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    InputDecoration decoration(String label, IconData icon, {String? hint}) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: colorScheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
        ),
      );
    }

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Perusahaan',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: nameController,
            enabled: enabled,
            textInputAction: TextInputAction.next,
            decoration: decoration('Nama Perusahaan', Icons.business_rounded),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Nama perusahaan wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: industryController,
                  enabled: enabled,
                  textInputAction: TextInputAction.next,
                  decoration: decoration('Industri', Icons.factory_outlined),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: phoneController,
                  enabled: enabled,
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.phone,
                  decoration: decoration('Telepon', Icons.phone_outlined),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: taglineController,
            enabled: enabled,
            textInputAction: TextInputAction.next,
            decoration: decoration(
              'Tagline / Slogan',
              Icons.short_text_rounded,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: emailController,
            enabled: enabled,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
            decoration: decoration('Email Resmi', Icons.mail_outline_rounded),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: websiteController,
            enabled: enabled,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.url,
            decoration: decoration('Website', Icons.language_rounded),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: addressController,
            enabled: enabled,
            maxLines: 2,
            decoration: decoration('Alamat', Icons.location_on_outlined),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: aboutController,
            enabled: enabled,
            maxLines: 3,
            decoration: decoration('Tentang Perusahaan', Icons.notes_rounded),
          ),
          if (visionController != null) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: visionController,
              enabled: enabled,
              maxLines: 3,
              decoration: decoration(
                'Visi Perusahaan',
                Icons.visibility_outlined,
                hint: 'Tuliskan visi jangka panjang perusahaan...',
              ),
            ),
          ],
          if (missionController != null) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: missionController,
              enabled: enabled,
              maxLines: 4,
              decoration: decoration(
                'Misi Perusahaan',
                Icons.flag_outlined,
                hint: 'Tuliskan poin-poin misi perusahaan...',
              ),
            ),
          ],
          if (latitudeController != null && longitudeController != null) ...[
            const SizedBox(height: 20),
            Text(
              'Titik Koordinat Lokasi (GPS)',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Dipakai untuk pemetaan toko terdekat di Shop Sphere dan referensi absensi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            if (onCaptureLocation != null) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: (!enabled || isFetchingLocation)
                      ? null
                      : onCaptureLocation,
                  icon: isFetchingLocation
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(
                    isFetchingLocation
                        ? 'Mengambil Lokasi GPS...'
                        : 'Ambil Lokasi GPS Saat Ini',
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: latitudeController,
                    enabled: enabled && !isFetchingLocation,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: decoration(
                      'Latitude',
                      Icons.explore_outlined,
                      hint: '-6.200000',
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final parsed = double.tryParse(text.replaceAll(',', '.'));
                      if (parsed == null || parsed < -90 || parsed > 90) {
                        return 'Harus -90 s.d. 90';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: longitudeController,
                    enabled: enabled && !isFetchingLocation,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: decoration(
                      'Longitude',
                      Icons.explore_rounded,
                      hint: '106.816666',
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return null;
                      final parsed = double.tryParse(text.replaceAll(',', '.'));
                      if (parsed == null || parsed < -180 || parsed > 180) {
                        return 'Harus -180 s.d. 180';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            if (radiusController != null) ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: radiusController,
                enabled: enabled && !isFetchingLocation,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: decoration(
                  'Radius Area (meter)',
                  Icons.radar_rounded,
                  hint: '100',
                ),
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isEmpty) return null;
                  final parsed = int.tryParse(text);
                  if (parsed == null || parsed <= 0) {
                    return 'Radius harus > 0 meter';
                  }
                  return null;
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _ReadOnlyCompanySection extends StatelessWidget {
  final CompanyProfileData company;

  const _ReadOnlyCompanySection({required this.company});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasCoords = company.latitude != null && company.longitude != null;
    final coordText = hasCoords
        ? '${company.latitude!.toStringAsFixed(6)}, ${company.longitude!.toStringAsFixed(6)}'
              '${company.radiusMeters != null ? ' (radius ${company.radiusMeters} m)' : ''}'
        : '-';

    final rows = [
      (
        Icons.mail_outline_rounded,
        'Email',
        company.email.isEmpty ? '-' : company.email,
      ),
      (
        Icons.phone_outlined,
        'Telepon',
        company.phone.isEmpty ? '-' : company.phone,
      ),
      (
        Icons.language_rounded,
        'Website',
        company.website.isEmpty ? '-' : company.website,
      ),
      (
        Icons.location_on_outlined,
        'Alamat',
        company.address.isEmpty ? '-' : company.address,
      ),
      (
        Icons.my_location_rounded,
        'Koordinat GPS',
        coordText,
      ),
      (
        Icons.notes_rounded,
        'Tentang',
        company.about.isEmpty ? '-' : company.about,
      ),
      (
        Icons.visibility_outlined,
        'Visi',
        company.vision.isEmpty ? '-' : company.vision,
      ),
      (
        Icons.flag_outlined,
        'Misi',
        company.mission.isEmpty ? '-' : company.mission,
      ),
    ];

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        children: [
          for (int i = 0; i < rows.length; i++) ...[
            ListTile(
              leading: Icon(rows[i].$1, color: colorScheme.primary),
              title: Text(
                rows[i].$2,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              subtitle: Text(
                rows[i].$3,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: (rows[i].$2 == 'Koordinat GPS' && hasCoords)
                  ? IconButton(
                      tooltip: 'Salin koordinat',
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      onPressed: () {
                        final raw =
                            '${company.latitude!.toStringAsFixed(6)}, ${company.longitude!.toStringAsFixed(6)}';
                        Clipboard.setData(ClipboardData(text: raw));
                        showCenterSnackBar(
                          context,
                          'Koordinat disalin: $raw',
                        );
                      },
                    )
                  : null,
            ),
            if (i < rows.length - 1)
              Divider(
                height: 1,
                indent: 56,
                color: colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
          ],
        ],
      ),
    );
  }
}
