import 'package:flutter/material.dart';

class LoginBody extends StatefulWidget {
  final String portalLabel;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onDismissError;
  final Future<void> Function(String identifier, String password) onSubmit;
  final ValueChanged<String>? onSelectLoginMethod;
  final ValueChanged<String>? onOpenRoute;
  final VoidCallback? onSwitchPortal;
  final bool showLoginOptions;
  final bool showLoginMethods;
  final bool enableLogin;
  final String? forgotPasswordRoute;
  final String? userRegisterRoute;
  final String? shopRegisterRoute;
  final List<String>? loginNotes;

  const LoginBody({
    super.key,
    this.portalLabel = 'MatrixSphere',
    required this.isLoading,
    required this.errorMessage,
    this.onDismissError,
    required this.onSubmit,
    this.onSelectLoginMethod,
    this.onOpenRoute,
    this.onSwitchPortal,
    this.showLoginOptions = false,
    this.showLoginMethods = false,
    this.enableLogin = true,
    this.forgotPasswordRoute,
    this.userRegisterRoute,
    this.shopRegisterRoute,
    this.loginNotes,
  });

  @override
  State<LoginBody> createState() => _LoginBodyState();
}

class _LoginBodyState extends State<LoginBody> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String _selectedMethod = 'email';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await widget.onSubmit(
      _emailController.text.trim(),
      _passwordController.text,
    );
  }

  List<String> get _resolvedLoginNotes {
    final customNotes = widget.loginNotes;
    if (customNotes != null && customNotes.isNotEmpty) {
      return customNotes;
    }
    return [
      'Akun Terdaftar ${widget.portalLabel}:',
      '• Gunakan email dan password yang terdaftar di Firebase Auth',
      '• Pastikan akun Anda memiliki izin akses ke ${widget.portalLabel}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = colorScheme.primary;
    final hasError =
        widget.errorMessage != null && widget.errorMessage!.trim().isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                // Ikon gembok + user
                Center(
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 74,
                          color: accent.withValues(alpha: 0.92),
                        ),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.person_rounded,
                              size: 26,
                              color: accent.withValues(alpha: 0.92),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Selamat Datang',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Masuk untuk mengakses dashboard ${widget.portalLabel}',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),

                // Pilihan ganti portal (opsional)
                if (widget.showLoginOptions &&
                    widget.onSwitchPortal != null) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: ActionChip(
                      avatar: Icon(Icons.swap_horiz_rounded, color: accent),
                      label: Text('Portal: ${widget.portalLabel}'),
                      onPressed: widget.isLoading
                          ? null
                          : widget.onSwitchPortal,
                    ),
                  ),
                ],

                const SizedBox(height: 18),

                // Kartu referensi akun
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: accent.withValues(alpha: 0.30)),
                  ),
                  child: DefaultTextStyle(
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: colorScheme.onSurface,
                      height: 1.45,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final line in _resolvedLoginNotes) Text(line),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Metode masuk (opsional)
                if (widget.showLoginMethods) ...[
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(
                        value: 'email',
                        label: Text('Email'),
                        icon: Icon(Icons.mail_outline_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: 'sso',
                        label: Text('SSO / ID'),
                        icon: Icon(Icons.badge_outlined, size: 18),
                      ),
                    ],
                    selected: {_selectedMethod},
                    onSelectionChanged: widget.isLoading
                        ? null
                        : (selection) {
                            final method = selection.first;
                            setState(() => _selectedMethod = method);
                            widget.onSelectLoginMethod?.call(method);
                          },
                  ),
                  const SizedBox(height: 16),
                ],

                // Banner error tepat di atas TextField email
                if (hasError) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.error.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline_rounded,
                          color: colorScheme.error,
                          size: 24,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.errorMessage!.trim(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.error,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        if (widget.onDismissError != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: widget.onDismissError,
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Field Email / Username
                TextFormField(
                  controller: _emailController,
                  enabled: !widget.isLoading,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => widget.onDismissError?.call(),
                  decoration: InputDecoration(
                    labelText: _selectedMethod == 'email'
                        ? 'Email / Username'
                        : 'ID / Username Portal',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  validator: (value) {
                    final text = (value ?? '').trim();
                    if (text.isEmpty) return 'Identifier wajib diisi.';
                    if (_selectedMethod == 'email' && !text.contains('@')) {
                      return 'Gunakan alamat email yang valid.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                // Field Password
                TextFormField(
                  controller: _passwordController,
                  enabled: !widget.isLoading,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => widget.onDismissError?.call(),
                  onFieldSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: widget.isLoading
                          ? null
                          : () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Password wajib diisi.';
                    }
                    return null;
                  },
                ),

                // Lupa Password
                if (widget.forgotPasswordRoute != null) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: widget.isLoading
                          ? null
                          : () => widget.onOpenRoute?.call(
                              widget.forgotPasswordRoute!,
                            ),
                      child: const Text('Lupa Password?'),
                    ),
                  ),
                ] else
                  const SizedBox(height: 22),

                // Tombol Masuk
                if (widget.enableLogin)
                  SizedBox(
                    height: 50,
                    child: FilledButton(
                      onPressed: widget.isLoading ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: colorScheme.onPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: widget.isLoading
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: colorScheme.onPrimary,
                              ),
                            )
                          : const Text(
                              'Masuk',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),

                // Registrasi User
                if (widget.userRegisterRoute != null) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: widget.isLoading
                        ? null
                        : () => widget.onOpenRoute?.call(
                            widget.userRegisterRoute!,
                          ),
                    child: const Text('Belum punya akun? Daftar Akun'),
                  ),
                ],

                // Registrasi Toko
                if (widget.shopRegisterRoute != null) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: widget.isLoading
                        ? null
                        : () => widget.onOpenRoute?.call(
                            widget.shopRegisterRoute!,
                          ),
                    icon: const Icon(Icons.storefront_rounded),
                    label: const Text('Daftar Toko Baru'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accent,
                      side: BorderSide(color: accent),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
