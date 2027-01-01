// matrixsphere/lib/presentations/auth/options/widgets/login_option_body.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

enum LoginOptionType { emailPassword, google, otp, biometric, sso }

class LoginOptionBody extends StatefulWidget {
  final MatrixAppSource? appSource;
  final String appName;
  final String? activeSessionHint;
  final bool isLoading;
  final bool showBiometric;
  final bool showSso;
  final bool isBiometricAvailable;
  final ValueChanged<LoginOptionType>? onSelectOption;
  final VoidCallback? onContinueAsGuest;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onRegister;
  final LoginOptionType? selectedOption;

  const LoginOptionBody({
    super.key,
    this.appSource,
    this.appName = 'MatrixSphere',
    this.activeSessionHint,
    this.isLoading = false,
    this.showBiometric = true,
    this.showSso = false,
    this.isBiometricAvailable = true,
    this.onSelectOption,
    this.onContinueAsGuest,
    this.onForgotPassword,
    this.onRegister,
    this.selectedOption,
  });

  @override
  State<LoginOptionBody> createState() => _LoginOptionBodyState();
}

class _LoginOptionBodyState extends State<LoginOptionBody> {
  UnifiedService get _unifiedService => UnifiedService.instance;
  MatrixAppSource get _appSource =>
      widget.appSource ?? _unifiedService.activeApp;

  @override
  void initState() {
    super.initState();
    _unifiedService.setCurrentRoute(AppRoutes.loginOption);
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: _appSource.key,
            appLabel: _appSource.label,
            screenName: 'login_option_screen',
            screenClass: 'LoginOptionBody',
          )
          .catchError((_) {}),
    );
  }

  void _logAction(String eventName, [Map<String, Object?>? params]) {
    unawaited(
      _unifiedService
          .logEvent(
            appKey: _appSource.key,
            appLabel: _appSource.label,
            eventName: eventName,
            route: AppRoutes.loginOption,
            params: <String, Object?>{
              'portal': widget.appName,
              ...?params,
            },
          )
          .catchError((_) {}),
    );
  }

  void _handleSelectOption(LoginOptionType option) {
    _logAction('login_option_selected', <String, Object?>{
      'method': option.name,
    });
    widget.onSelectOption?.call(option);
  }

  void _handleContinueAsGuest() {
    _logAction('login_option_guest');
    widget.onContinueAsGuest?.call();
  }

  void _handleForgotPassword() {
    _logAction('login_option_forgot_password');
    widget.onForgotPassword?.call();
  }

  void _handleRegister() {
    _logAction('login_option_register');
    widget.onRegister?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLoading = widget.isLoading;
    final appName = widget.appName;
    final showBiometric = widget.showBiometric;
    final showSso = widget.showSso;
    final isBiometricAvailable = widget.isBiometricAvailable;
    final activeSessionHint = widget.activeSessionHint;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Banner
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.primary,
                    child: Icon(
                      Icons.security_outlined,
                      size: 28,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilih Metode Masuk',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Akses dashboard $appName menggunakan metode autentikasi yang tersedia.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          if (isLoading) ...[
            const LinearProgressIndicator(),
            const SizedBox(height: 16),
          ],

          Text(
            'Metode Autentikasi',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 10),

          // Opsi Email & Password
          _buildOptionCard(
            context,
            optionType: LoginOptionType.emailPassword,
            icon: Icons.password_outlined,
            title: 'Email & Kata Sandi',
            subtitle: 'Masuk menggunakan email dan kata sandi yang terdaftar.',
            badge: 'Utama',
            enabled: !isLoading,
            onTap: () => _handleSelectOption(LoginOptionType.emailPassword),
          ),
          const SizedBox(height: 10),

          // Opsi Google
          _buildOptionCard(
            context,
            optionType: LoginOptionType.google,
            icon: Icons.g_mobiledata_rounded,
            title: 'Akun Google',
            subtitle: 'Masuk cepat menggunakan akun Google Anda.',
            enabled: !isLoading,
            onTap: () => _handleSelectOption(LoginOptionType.google),
          ),
          const SizedBox(height: 10),

          // Opsi Nomor HP (SMS OTP)
          _buildOptionCard(
            context,
            optionType: LoginOptionType.otp,
            icon: Icons.phonelink_lock_outlined,
            title: 'Nomor HP (SMS OTP)',
            subtitle:
                'Verifikasi cepat 6 digit via SMS tanpa perlu kata sandi.',
            enabled: !isLoading,
            onTap: () => _handleSelectOption(LoginOptionType.otp),
          ),

          // Opsi Biometrik
          if (showBiometric) ...[
            const SizedBox(height: 10),
            _buildOptionCard(
              context,
              optionType: LoginOptionType.biometric,
              icon: Icons.fingerprint,
              title: 'Kunci Biometrik',
              subtitle: isBiometricAvailable
                  ? 'Buka kunci sesi aktif dengan sidik jari atau wajah.'
                  : 'Perangkat belum mengaktifkan atau tidak mendukung biometrik.',
              enabled: !isLoading && isBiometricAvailable,
              onTap: () => _handleSelectOption(LoginOptionType.biometric),
            ),
          ],

          // Opsi SSO (Opsional)
          if (showSso) ...[
            const SizedBox(height: 10),
            _buildOptionCard(
              context,
              optionType: LoginOptionType.sso,
              icon: Icons.badge_outlined,
              title: 'SSO / Akun Terintegrasi',
              subtitle: 'Masuk melalui penyedia identitas organisasi.',
              enabled: !isLoading,
              onTap: () => _handleSelectOption(LoginOptionType.sso),
            ),
          ],

          const SizedBox(height: 20),

          // Tombol Lanjutkan sebagai Tamu
          if (widget.onContinueAsGuest != null) ...[
            OutlinedButton.icon(
              onPressed: isLoading ? null : _handleContinueAsGuest,
              icon: const Icon(Icons.person_outline_rounded, size: 20),
              label: const Text('Lanjutkan sebagai Tamu'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Tautan Lupa Kata Sandi
          if (widget.onForgotPassword != null)
            Center(
              child: TextButton.icon(
                onPressed: isLoading ? null : _handleForgotPassword,
                icon: const Icon(Icons.lock_reset, size: 18),
                label: const Text('Lupa kata sandi? Reset di sini'),
              ),
            ),

          // Tautan Registrasi Akun Baru
          if (widget.onRegister != null)
            Center(
              child: TextButton.icon(
                onPressed: isLoading ? null : _handleRegister,
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18),
                label: const Text('Belum punya akun? Daftar di sini'),
              ),
            ),

          if (activeSessionHint != null && activeSessionHint.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 16,
                  color: Colors.green,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    activeSessionHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildOptionCard(
    BuildContext context, {
    required LoginOptionType optionType,
    required IconData icon,
    required String title,
    required String subtitle,
    String? badge,
    bool enabled = true,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final bool isSelectedLoading =
        widget.isLoading && widget.selectedOption == optionType;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: theme.dividerColor.withValues(alpha: enabled ? 0.6 : 0.25),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: enabled
                      ? theme.colorScheme.primary.withValues(alpha: 0.1)
                      : theme.disabledColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: enabled
                      ? theme.colorScheme.primary
                      : theme.disabledColor,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: enabled ? null : theme.disabledColor,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              badge,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: enabled ? Colors.grey[700] : theme.disabledColor,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelectedLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  Icons.chevron_right,
                  color: enabled ? Colors.grey : theme.disabledColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
