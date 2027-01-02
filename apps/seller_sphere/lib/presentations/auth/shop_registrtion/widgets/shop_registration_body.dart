import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/auth/shop_registrtion/data/shop_registration_data.dart';

class ShopRegistrationBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController authEmailController;
  final TextEditingController shopNameController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController cityController;
  final TextEditingController taglineController;
  final TextEditingController passwordController;

  final String selectedCategory;
  final bool requestVoucherSalesAccount;
  final bool acceptedTerms;
  final bool isSubmitting;
  final bool isCheckingAccount;
  final bool isFetchingLocation;
  final bool isAuthenticated;
  final bool needsPassword;
  final bool isAccountVerified;
  final bool isAccountNotFound;
  final bool obscurePassword;
  final double? latitude;
  final double? longitude;
  final String? verifiedUserLabel;
  final String? accountErrorMessage;
  final String? errorMessage;

  final ValueChanged<String>? onAuthEmailChanged;
  final ValueChanged<String>? onPasswordChanged;
  final VoidCallback onVerifyAccount;
  final VoidCallback onGoToUserRegistration;
  final VoidCallback? onFetchLocation;
  final ValueChanged<String>? onShopNameChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<bool> onVoucherSalesChanged;
  final ValueChanged<bool> onAcceptedTermsChanged;
  final VoidCallback onToggleObscurePassword;
  final VoidCallback onSubmit;
  final VoidCallback? onGoToLogin;
  final VoidCallback? onDismissError;

  const ShopRegistrationBody({
    super.key,
    required this.formKey,
    required this.authEmailController,
    required this.shopNameController,
    required this.emailController,
    required this.phoneController,
    required this.addressController,
    required this.cityController,
    required this.taglineController,
    required this.passwordController,
    required this.selectedCategory,
    required this.requestVoucherSalesAccount,
    required this.acceptedTerms,
    required this.isSubmitting,
    this.isCheckingAccount = false,
    this.isFetchingLocation = false,
    required this.isAuthenticated,
    this.needsPassword = false,
    this.isAccountVerified = false,
    this.isAccountNotFound = false,
    this.obscurePassword = true,
    this.latitude,
    this.longitude,
    this.verifiedUserLabel,
    this.accountErrorMessage,
    this.errorMessage,
    this.onAuthEmailChanged,
    this.onPasswordChanged,
    required this.onVerifyAccount,
    required this.onGoToUserRegistration,
    this.onFetchLocation,
    this.onShopNameChanged,
    required this.onCategoryChanged,
    required this.onVoucherSalesChanged,
    required this.onAcceptedTermsChanged,
    required this.onToggleObscurePassword,
    required this.onSubmit,
    this.onGoToLogin,
    this.onDismissError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasError = errorMessage != null && errorMessage!.trim().isNotEmpty;
    final hasAccountError =
        accountErrorMessage != null && accountErrorMessage!.trim().isNotEmpty;
    final canEditShopForm = isAccountVerified && !isSubmitting;

    // 3 status visual kartu & tombol verifikasi:
    // - Unselect (belum diverifikasi): abu-abu netral
    // - Select (berhasil ditemukan & terverifikasi): hijau
    // - Select Error (tidak ditemukan / error): merah
    final Color verifyAccentColor = isAccountVerified
        ? Colors.green.shade700
        : (hasAccountError || isAccountNotFound)
        ? scheme.error
        : scheme.outline;
    final Color verifyForegroundColor = isAccountVerified
        ? Colors.white
        : (hasAccountError || isAccountNotFound)
        ? scheme.onError
        : scheme.onSurfaceVariant;
    final Color verifyBgColor = isAccountVerified
        ? Colors.green.shade700
        : (hasAccountError || isAccountNotFound)
        ? scheme.error
        : scheme.surfaceContainerHighest;
    final String verifyLabel = isCheckingAccount
        ? 'Memverifikasi Email...'
        : isAccountNotFound
        ? 'Belum Punya Akun'
        : hasAccountError
        ? 'Coba Verifikasi Ulang'
        : isAccountVerified
        ? 'Verifikasi Ulang Email'
        : 'Verifikasi Email Shop Sphere';
    final IconData verifyIcon = isAccountNotFound
        ? Icons.person_off_outlined
        : hasAccountError
        ? Icons.error_outline_rounded
        : isAccountVerified
        ? Icons.check_circle_rounded
        : Icons.verified_outlined;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Langkah 1: Verifikasi Email / Username Akun Shop Sphere
                Card(
                  elevation: 0,
                  color: verifyAccentColor.withValues(alpha: 0.08),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: verifyAccentColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isAccountVerified
                                  ? Icons.verified_user_rounded
                                  : Icons.email_outlined,
                              color: isAccountVerified
                                  ? Colors.green
                                  : scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Langkah 1: Email Akun Shop Sphere',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (isAccountVerified)
                              const Chip(
                                label: Text(
                                  'Terverifikasi',
                                  style: TextStyle(fontSize: 11),
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAccountVerified
                              ? (verifiedUserLabel ??
                                    'Akun terverifikasi. Silakan lanjutkan pendaftaran toko di bawah.')
                              : 'Masukkan email (atau username) yang terdaftar di Shop Sphere — tidak perlu menghafal UID.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: authEmailController,
                          enabled: !isSubmitting && !isCheckingAccount,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: needsPassword
                              ? TextInputAction.next
                              : TextInputAction.done,
                          onChanged: onAuthEmailChanged,
                          onFieldSubmitted: (_) {
                            if (!needsPassword &&
                                !isCheckingAccount &&
                                !isSubmitting) {
                              FocusScope.of(context).unfocus();
                              onVerifyAccount();
                            }
                          },
                          decoration: const InputDecoration(
                            labelText: 'Email / Username Shop Sphere *',
                            hintText: 'contoh: nama@email.com atau budi.shop',
                            prefixIcon: Icon(Icons.alternate_email_rounded),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                        if (needsPassword) ...[
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: passwordController,
                            enabled: !isSubmitting && !isCheckingAccount,
                            obscureText: obscurePassword,
                            textInputAction: TextInputAction.done,
                            onChanged: onPasswordChanged,
                            onFieldSubmitted: (_) {
                              if (!isCheckingAccount && !isSubmitting) {
                                FocusScope.of(context).unfocus();
                                onVerifyAccount();
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Password Akun Shop Sphere *',
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                              suffixIcon: IconButton(
                                onPressed: isSubmitting
                                    ? null
                                    : onToggleObscurePassword,
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ],
                        if (accountErrorMessage != null &&
                            accountErrorMessage!.trim().isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            accountErrorMessage!,
                            style: TextStyle(
                              color: scheme.error,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: verifyBgColor,
                            foregroundColor: verifyForegroundColor,
                          ),
                          onPressed: (isCheckingAccount || isSubmitting)
                              ? null
                              : (isAccountNotFound
                                    ? onGoToUserRegistration
                                    : onVerifyAccount),
                          icon: isCheckingAccount
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: verifyForegroundColor,
                                  ),
                                )
                              : Icon(verifyIcon, size: 18),
                          label: Text(verifyLabel),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                if (hasError) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: scheme.error.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: scheme.error.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline, color: scheme.error),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            errorMessage!.trim(),
                            style: TextStyle(color: scheme.error, fontSize: 13),
                          ),
                        ),
                        if (onDismissError != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            onPressed: onDismissError,
                            icon: Icon(
                              Icons.close,
                              color: scheme.error,
                              size: 18,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Langkah 2: Formulir Pendaftaran Toko (terbuka setelah akun terverifikasi)
                _FormSectionTitle(
                  icon: Icons.storefront_rounded,
                  title: isAccountVerified
                      ? 'Langkah 2: Identitas Toko'
                      : 'Langkah 2: Identitas Toko (Terkunci sebelum email terverifikasi)',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: shopNameController,
                  enabled: canEditShopForm,
                  textInputAction: TextInputAction.next,
                  onChanged: onShopNameChanged,
                  decoration: const InputDecoration(
                    labelText: 'Nama Toko / Usaha *',
                    hintText: 'Contoh: Berkah Jaya Mart',
                    prefixIcon: Icon(Icons.store_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 3) {
                      return 'Nama toko minimal 3 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.fingerprint_rounded,
                        size: 18,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Shop ID dibuat otomatis dan unik oleh sistem (auto-key Firebase). '
                          'Nama toko bebas diubah dan kepemilikan toko dapat dipindahtangankan/dijual.',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: ShopRegistrationData.categories
                          .contains(selectedCategory)
                      ? selectedCategory
                      : ShopRegistrationData.categories.first,
                  isExpanded: true,
                  menuMaxHeight: 320,
                  dropdownColor: scheme.surfaceContainerHigh,
                  disabledHint: Text(
                    ShopRegistrationData.categories.contains(selectedCategory)
                        ? selectedCategory
                        : ShopRegistrationData.categories.first,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: scheme.onSurface.withValues(alpha: 0.45)),
                  ),
                  decoration: InputDecoration(
                    labelText: 'Kategori Usaha *',
                    enabled: canEditShopForm,
                    helperText: canEditShopForm
                        ? null
                        : 'Verifikasi email Shop Sphere terlebih dahulu untuk memilih kategori.',
                    prefixIcon: const Icon(Icons.category_outlined),
                    border: const OutlineInputBorder(),
                  ),
                  items: ShopRegistrationData.categories
                      .map(
                        (c) => DropdownMenuItem<String>(
                          value: c,
                          child: Text(c, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: canEditShopForm
                      ? (val) {
                          if (val != null) onCategoryChanged(val);
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: taglineController,
                  enabled: canEditShopForm,
                  maxLines: 2,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Tagline / Deskripsi Singkat (opsional)',
                    hintText: 'Contoh: Agen voucher WiFi & perlengkapan jaringan',
                    prefixIcon: Icon(Icons.description_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 20),

                // Bagian Kontak & Lokasi
                const _FormSectionTitle(
                  icon: Icons.location_on_outlined,
                  title: 'Kontak & Alamat Usaha',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailController,
                  enabled: canEditShopForm,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email Toko *',
                    prefixIcon: Icon(Icons.email_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (!ShopRegistrationData.isValidEmail(val ?? '')) {
                      return 'Masukkan alamat email yang valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneController,
                  enabled: canEditShopForm,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'No. WhatsApp / Telepon *',
                    hintText: '08xxxxxxxxxx',
                    prefixIcon: Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (!ShopRegistrationData.isValidPhone(val ?? '')) {
                      return 'Masukkan nomor telepon valid (9-15 digit).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                // Tombol ambil titik koordinat GPS & isi otomatis alamat
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (latitude != null && longitude != null)
                          ? Colors.green.withValues(alpha: 0.5)
                          : scheme.outlineVariant,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            (latitude != null && longitude != null)
                                ? Icons.location_on_rounded
                                : Icons.my_location_rounded,
                            size: 18,
                            color: (latitude != null && longitude != null)
                                ? Colors.green
                                : scheme.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              (latitude != null && longitude != null)
                                  ? 'Koordinat: ${latitude!.toStringAsFixed(6)}, ${longitude!.toStringAsFixed(6)}'
                                  : 'Titik Koordinat Toko (GPS)',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            (canEditShopForm &&
                                !isFetchingLocation &&
                                onFetchLocation != null)
                            ? onFetchLocation
                            : null,
                        icon: isFetchingLocation
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.gps_fixed_rounded, size: 18),
                        label: Text(
                          isFetchingLocation
                              ? 'Mengambil Lokasi & Alamat...'
                              : (latitude != null && longitude != null)
                                  ? 'Perbarui Koordinat & Alamat'
                                  : 'Ambil Koordinat & Isi Alamat Otomatis',
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Koordinat disimpan ke profil toko untuk absensi pekerja & pencarian toko terdekat.',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: cityController,
                  enabled: canEditShopForm,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Kota / Kabupaten *',
                    hintText: 'Contoh: Cianjur',
                    prefixIcon: Icon(Icons.location_city_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().isEmpty) {
                      return 'Kota / kabupaten wajib diisi.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressController,
                  enabled: canEditShopForm,
                  maxLines: 3,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap Toko *',
                    hintText: 'Nama jalan, RT/RW, desa/kelurahan, kecamatan',
                    prefixIcon: Icon(Icons.home_work_outlined),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    if (val == null || val.trim().length < 8) {
                      return 'Alamat lengkap minimal 8 karakter.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: acceptedTerms,
                  onChanged: canEditShopForm
                      ? (val) => onAcceptedTermsChanged(val ?? false)
                      : null,
                  title: const Text(
                    'Saya menyatakan data toko benar dan siap diverifikasi '
                    'oleh Divisi 9 Matrix Sphere.',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
                const SizedBox(height: 14),

                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: canEditShopForm ? onSubmit : null,
                    icon: isSubmitting
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: scheme.onPrimary,
                            ),
                          )
                        : const Icon(Icons.send_rounded),
                    label: Text(
                      isSubmitting
                          ? 'Mengirim Pengajuan...'
                          : 'Ajukan Pendaftaran Toko',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _FormSectionTitle({
    required this.icon,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}
