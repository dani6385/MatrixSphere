import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/auth/shop_registrtion/data/shop_registration_data.dart';



class ShopRegistrationBody extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController shopNameController;
  final TextEditingController shopIdController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController cityController;
  final TextEditingController taglineController;

  final String selectedCategory;
  final bool requestVoucherSalesAccount;
  final bool acceptedTerms;
  final bool isSubmitting;
  final bool isAuthenticated;
  final String? activeUid;
  final String? errorMessage;

  final ValueChanged<String> onShopNameChanged;
  final ValueChanged<String>? onShopIdChanged;
  final ValueChanged<String> onCategoryChanged;
  final ValueChanged<bool> onVoucherSalesChanged;
  final ValueChanged<bool> onAcceptedTermsChanged;
  final VoidCallback onSubmit;
  final VoidCallback? onGoToLogin;
  final VoidCallback? onDismissError;

  const ShopRegistrationBody({
    super.key,
    required this.formKey,
    required this.shopNameController,
    required this.shopIdController,
    required this.emailController,
    required this.phoneController,
    required this.addressController,
    required this.cityController,
    required this.taglineController,
    required this.selectedCategory,
    required this.requestVoucherSalesAccount,
    required this.acceptedTerms,
    required this.isSubmitting,
    required this.isAuthenticated,
    this.activeUid,
    this.errorMessage,
    required this.onShopNameChanged,
    this.onShopIdChanged,
    required this.onCategoryChanged,
    required this.onVoucherSalesChanged,
    required this.onAcceptedTermsChanged,
    required this.onSubmit,
    this.onGoToLogin,
    this.onDismissError,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasError = errorMessage != null && errorMessage!.trim().isNotEmpty;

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
                // Info Banner Status Akun & Alur Approval
                Card(
                  elevation: 0,
                  color: (isAuthenticated ? scheme.primaryContainer : Colors.orange.shade100)
                      .withValues(alpha: 0.55),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: (isAuthenticated ? scheme.primary : Colors.orange)
                          .withValues(alpha: 0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isAuthenticated
                                  ? Icons.storefront_rounded
                                  : Icons.lock_outline_rounded,
                              color: isAuthenticated
                                  ? scheme.primary
                                  : Colors.orange.shade800,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAuthenticated
                                    ? 'Buka Toko di Seller Sphere'
                                    : 'Login Diperlukan',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isAuthenticated
                              ? 'Owner UID: ${activeUid ?? '-'}\n'
                                'Pengajuan akan masuk ke antrean approval Divisi 9 Matrix Sphere '
                                'dengan status Pending.'
                              : 'Untuk mendaftarkan toko, silakan login menggunakan akun '
                                'Shop Sphere (shopUid) terlebih dahulu.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (!isAuthenticated && onGoToLogin != null) ...[
                          const SizedBox(height: 10),
                          FilledButton.icon(
                            onPressed: onGoToLogin,
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: const Text('Login Akun Shop Sphere'),
                          ),
                        ],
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
                            icon: Icon(Icons.close, color: scheme.error, size: 18),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Bagian 1: Identitas Toko
                _FormSectionTitle(
                  icon: Icons.badge_outlined,
                  title: 'Identitas Toko',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: shopNameController,
                  enabled: !isSubmitting && isAuthenticated,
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
                TextFormField(
                  controller: shopIdController,
                  enabled: !isSubmitting && isAuthenticated,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  onChanged: onShopIdChanged,
                  decoration: const InputDecoration(
                    labelText: 'Shop ID (unik) *',
                    hintText: 'Contoh: BERKAH_JAYA_MART',
                    helperText: 'Huruf kapital, angka, dan underscore (3-32 karakter).',
                    prefixIcon: Icon(Icons.tag_rounded),
                    border: OutlineInputBorder(),
                  ),
                  validator: (val) {
                    final normalized = (val ?? '').trim().toUpperCase();
                    if (!ShopRegistrationData.isValidShopId(normalized)) {
                      return 'Shop ID hanya boleh A-Z, 0-9, dan _ (3-32 karakter).';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: ShopRegistrationData.categories
                          .contains(selectedCategory)
                      ? selectedCategory
                      : ShopRegistrationData.categories.first,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Usaha *',
                    prefixIcon: Icon(Icons.category_outlined),
                    border: OutlineInputBorder(),
                  ),
                  items: ShopRegistrationData.categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (!isSubmitting && isAuthenticated)
                      ? (val) {
                          if (val != null) onCategoryChanged(val);
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: taglineController,
                  enabled: !isSubmitting && isAuthenticated,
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

                // Bagian 2: Kontak & Lokasi
                _FormSectionTitle(
                  icon: Icons.location_on_outlined,
                  title: 'Kontak & Alamat Usaha',
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: emailController,
                  enabled: !isSubmitting && isAuthenticated,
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
                  enabled: !isSubmitting && isAuthenticated,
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
                TextFormField(
                  controller: cityController,
                  enabled: !isSubmitting && isAuthenticated,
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
                  enabled: !isSubmitting && isAuthenticated,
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

                // Opsi Sales Voucher WiFi
                Card(
                  elevation: 0,
                  color: scheme.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                  child: SwitchListTile(
                    title: const Text('Ajukan Akun Sales Voucher WiFi'),
                    subtitle: const Text(
                      'Menyiapkan ID sales untuk menjual voucher MikroTik '
                      'di Seller Sphere & transaksi offline.',
                    ),
                    value: requestVoucherSalesAccount,
                    onChanged: (!isSubmitting && isAuthenticated)
                        ? onVoucherSalesChanged
                        : null,
                  ),
                ),
                const SizedBox(height: 8),

                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: acceptedTerms,
                  onChanged: (!isSubmitting && isAuthenticated)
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
                    onPressed: (isAuthenticated && !isSubmitting)
                        ? onSubmit
                        : null,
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
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}
