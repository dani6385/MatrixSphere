import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';
import 'profile_form.dart';

class UserProfileData {
  final String displayName;
  final String username;
  final String email;
  final String role;
  final String division;
  final String phone;
  final String bio;
  final String? photoUrl;
  final String? bannerUrl;
  final num balance;
  final String currency;
  final int? balanceUpdatedAt;
  final bool emailVerified;
  final bool googleLinked;
  final bool canEditPersonal;
  final bool canEditOrganization;

  const UserProfileData({
    this.displayName = '',
    this.username = '',
    this.email = '',
    this.role = 'Member',
    this.division = '-',
    this.phone = '',
    this.bio = '',
    this.photoUrl,
    this.bannerUrl,
    this.balance = 0,
    this.currency = 'IDR',
    this.balanceUpdatedAt,
    this.emailVerified = false,
    this.googleLinked = false,
    this.canEditPersonal = false,
    this.canEditOrganization = false,
  });
}

class UserProfileBody extends StatelessWidget {
  final UserProfileData profile;
  final MatrixAppSource appSource;
  final bool isEditing;
  final bool isUploadingPhoto;
  final bool isUploadingBanner;
  final bool isLinkingGoogle;
  final bool isVerifyingEmail;
  final bool canEditPersonal;
  final bool canEditOrganization;
  final GlobalKey<FormState> formKey;
  final TextEditingController displayNameController;
  final TextEditingController? usernameController;
  final TextEditingController roleController;
  final TextEditingController divisionController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController bioController;
  final VoidCallback? onPickPhoto;
  final VoidCallback? onPickBanner;
  final VoidCallback? onShowQr;
  final VoidCallback? onOpenWallet;
  final VoidCallback? onLinkGoogle;
  final VoidCallback? onVerifyEmail;
  final Future<void> Function() onRefresh;

  const UserProfileBody({
    super.key,
    required this.profile,
    this.appSource = MatrixAppSource.matrixSphere,
    required this.isEditing,
    this.isUploadingPhoto = false,
    this.isUploadingBanner = false,
    this.isLinkingGoogle = false,
    this.isVerifyingEmail = false,
    this.canEditPersonal = false,
    this.canEditOrganization = false,
    required this.formKey,
    required this.displayNameController,
    this.usernameController,
    required this.roleController,
    required this.divisionController,
    required this.emailController,
    required this.phoneController,
    required this.bioController,
    this.onPickPhoto,
    this.onPickBanner,
    this.onShowQr,
    this.onOpenWallet,
    this.onLinkGoogle,
    this.onVerifyEmail,
    required this.onRefresh,
  });

  String _resolveDisplayName() {
    final trimmed = profile.displayName.trim();
    if (trimmed.isNotEmpty) return trimmed;

    return switch (appSource) {
      MatrixAppSource.shopSphere => 'Pengguna Shop Sphere',
      MatrixAppSource.sellerSphere => 'Pengguna Seller Sphere',
      MatrixAppSource.clientConnect => 'Pengguna Client Connect',
      MatrixAppSource.adminMikrotik => 'Admin MikroTik',
      MatrixAppSource.matrixSphere => 'Pengguna Matrix Sphere',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasBanner =
        profile.bannerUrl != null && profile.bannerUrl!.trim().isNotEmpty;
    final hasPhoto =
        profile.photoUrl != null && profile.photoUrl!.trim().isNotEmpty;

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(bottom: isEditing ? 104 : 36),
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
                          profile.bannerUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.12),
                              Colors.black.withValues(alpha: 0.58),
                            ],
                          ),
                        ),
                      ),
                      if (canEditPersonal && isEditing && onPickBanner != null)
                        Positioned(
                          right: 12,
                          bottom: 12,
                          child: Material(
                            color: colorScheme.primary,
                            shape: const CircleBorder(),
                            elevation: 3,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isUploadingBanner ? null : onPickBanner,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: isUploadingBanner
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.wallpaper_rounded,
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
                        child: hasPhoto
                            ? Image.network(
                                profile.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _avatarFallback(colorScheme),
                              )
                            : _avatarFallback(colorScheme),
                      ),
                      if (canEditPersonal && isEditing && onPickPhoto != null)
                        Positioned(
                          right: 2,
                          bottom: 2,
                          child: Material(
                            color: colorScheme.primary,
                            shape: const CircleBorder(),
                            elevation: 3,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: isUploadingPhoto ? null : onPickPhoto,
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: isUploadingPhoto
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
                  _resolveDisplayName(),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                if (profile.username.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    '@${profile.username.trim()}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _PillBadge(
                      icon: Icons.verified_user_outlined,
                      label: profile.role.isNotEmpty ? profile.role : 'Member',
                    ),
                    if (profile.division.isNotEmpty && profile.division != '-')
                      _PillBadge(
                        icon: Icons.apartment_rounded,
                        label: profile.division,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                if (!isEditing) ...[
                  _WalletBalanceCard(
                    balance: profile.balance,
                    currency: profile.currency,
                    onOpenWallet: onOpenWallet,
                  ),
                  const SizedBox(height: 16),
                ],
                if (isEditing)
                  ProfileForm(
                    formKey: formKey,
                    displayNameController: displayNameController,
                    usernameController: usernameController,
                    roleController: roleController,
                    divisionController: divisionController,
                    emailController: emailController,
                    phoneController: phoneController,
                    bioController: bioController,
                    enabled: !(isUploadingPhoto || isUploadingBanner),
                    canEditPersonal: canEditPersonal,
                    canEditOrganization: canEditOrganization,
                  )
                else ...[
                  _ReadOnlyProfileSection(profile: profile),
                  if (onLinkGoogle != null || onVerifyEmail != null) ...[
                    const SizedBox(height: 16),
                    _AccountSecurityCard(
                      emailVerified: profile.emailVerified,
                      googleLinked: profile.googleLinked,
                      isLinkingGoogle: isLinkingGoogle,
                      isVerifyingEmail: isVerifyingEmail,
                      onLinkGoogle: onLinkGoogle,
                      onVerifyEmail: onVerifyEmail,
                    ),
                  ],
                  if (onShowQr != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: onShowQr,
                        icon: const Icon(Icons.qr_code_2_rounded),
                        label: const Text('Tampilkan QR UID Saya'),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarFallback(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.primaryContainer,
      child: Icon(
        Icons.person_rounded,
        size: 48,
        color: colorScheme.onPrimaryContainer,
      ),
    );
  }
}

class _WalletBalanceCard extends StatefulWidget {
  final num balance;
  final String currency;
  final VoidCallback? onOpenWallet;

  const _WalletBalanceCard({
    required this.balance,
    this.currency = 'IDR',
    this.onOpenWallet,
  });

  @override
  State<_WalletBalanceCard> createState() => _WalletBalanceCardState();
}

class _WalletBalanceCardState extends State<_WalletBalanceCard> {
  bool _obscureBalance = false;

  String _formatAmount(num value) {
    final upperCurrency = widget.currency.trim().toUpperCase();
    final isNegative = value < 0;
    final absInt = value.abs().round();
    final digits = absInt.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }
    final prefix = upperCurrency.isEmpty || upperCurrency == 'IDR'
        ? 'Rp '
        : '$upperCurrency ';
    return '${isNegative ? '-' : ''}$prefix$buffer';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primaryContainer,
            colorScheme.secondaryContainer.withValues(alpha: 0.85),
          ],
        ),
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 20,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Saldo UID',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: _obscureBalance
                    ? 'Tampilkan saldo'
                    : 'Sembunyikan saldo',
                icon: Icon(
                  _obscureBalance
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 20,
                  color: colorScheme.onPrimaryContainer,
                ),
                onPressed: () =>
                    setState(() => _obscureBalance = !_obscureBalance),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _obscureBalance ? 'Rp •••••••' : _formatAmount(widget.balance),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 13,
                color: colorScheme.onPrimaryContainer.withValues(alpha: 0.72),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  'Hanya baca • Dikelola sistem',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer.withValues(
                      alpha: 0.78,
                    ),
                  ),
                ),
              ),
              if (widget.onOpenWallet != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: widget.onOpenWallet,
                  icon: const Icon(Icons.chevron_right_rounded, size: 16),
                  label: const Text('Detail'),
                ),
            ],
          ),
        ],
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

class _AccountSecurityCard extends StatelessWidget {
  final bool emailVerified;
  final bool googleLinked;
  final bool isLinkingGoogle;
  final bool isVerifyingEmail;
  final VoidCallback? onLinkGoogle;
  final VoidCallback? onVerifyEmail;

  const _AccountSecurityCard({
    required this.emailVerified,
    required this.googleLinked,
    required this.isLinkingGoogle,
    required this.isVerifyingEmail,
    this.onLinkGoogle,
    this.onVerifyEmail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
          ListTile(
            leading: Icon(
              emailVerified
                  ? Icons.mark_email_read_outlined
                  : Icons.mark_email_unread_outlined,
              color: emailVerified ? Colors.green : colorScheme.error,
            ),
            title: const Text(
              'Verifikasi Email',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              emailVerified
                  ? 'Email akun sudah terverifikasi'
                  : 'Email belum terverifikasi',
            ),
            trailing: emailVerified
                ? const Icon(Icons.check_circle_rounded, color: Colors.green)
                : (onVerifyEmail != null
                      ? FilledButton.tonal(
                          onPressed: isVerifyingEmail ? null : onVerifyEmail,
                          child: isVerifyingEmail
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Verifikasi'),
                        )
                      : null),
          ),
          Divider(
            height: 1,
            indent: 56,
            color: colorScheme.outlineVariant.withValues(alpha: 0.4),
          ),
          ListTile(
            leading: Icon(
              Icons.g_mobiledata_rounded,
              size: 28,
              color: googleLinked ? Colors.green : colorScheme.primary,
            ),
            title: const Text(
              'Tautan Akun Google',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              googleLinked
                  ? 'Terhubung ke Google (UID sama)'
                  : 'Belum terhubung ke Google',
            ),
            trailing: googleLinked
                ? const Icon(Icons.check_circle_rounded, color: Colors.green)
                : (onLinkGoogle != null
                      ? OutlinedButton(
                          onPressed: isLinkingGoogle ? null : onLinkGoogle,
                          child: isLinkingGoogle
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Tautkan'),
                        )
                      : null),
          ),
        ],
      ),
    );
  }
}

class _ReadOnlyProfileSection extends StatelessWidget {
  final UserProfileData profile;

  const _ReadOnlyProfileSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final rows = [
      (
        Icons.alternate_email_rounded,
        'Username Login',
        profile.username.trim().isEmpty
            ? 'Belum diatur'
            : '@${profile.username.trim()}',
      ),
      (
        Icons.mail_outline_rounded,
        'Email',
        profile.email.isEmpty ? '-' : profile.email,
      ),
      (
        Icons.phone_outlined,
        'Telepon',
        profile.phone.isEmpty ? '-' : profile.phone,
      ),
      (Icons.notes_rounded, 'Bio', profile.bio.isEmpty ? '-' : profile.bio),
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
