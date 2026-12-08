import 'package:flutter/material.dart';

class ShopLoginScreen extends StatefulWidget {
  final Future<void> Function(String phoneNumber)? onPhoneLogin;
  final Future<void> Function(String userOrEmail, String password)?
      onUserPasswordLogin;
  final Future<void> Function()? onGoogleLogin;
  final Future<void> Function()? onFacebookLogin;
  final Future<void> Function()? onWhatsAppLogin;
  final Future<void> Function()? onTikTokLogin;

  const ShopLoginScreen({
    super.key,
    this.onPhoneLogin,
    this.onUserPasswordLogin,
    this.onGoogleLogin,
    this.onFacebookLogin,
    this.onWhatsAppLogin,
    this.onTikTokLogin,
  });

  @override
  State<ShopLoginScreen> createState() => _ShopLoginScreenState();
}

class _ShopLoginScreenState extends State<ShopLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final GlobalKey<FormState> _phoneFormKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _credentialFormKey = GlobalKey<FormState>();

  String _selectedCountryCode = '+62';
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleAuthAction(Future<void> Function()? action) async {
    if (action == null || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      await action();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal login: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _submitPhoneLogin() {
    if (!(_phoneFormKey.currentState?.validate() ?? false)) return;
    final raw = _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final fullPhone = '$_selectedCountryCode$raw';
    _handleAuthAction(
      widget.onPhoneLogin != null ? () => widget.onPhoneLogin!(fullPhone) : null,
    );
  }

  void _submitUserPasswordLogin() {
    if (!(_credentialFormKey.currentState?.validate() ?? false)) return;
    final user = _userController.text.trim();
    final password = _passwordController.text;
    _handleAuthAction(
      widget.onUserPasswordLogin != null
          ? () => widget.onUserPasswordLogin!(user, password)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const softPurple = Color(0xFFD6C2FF);
    const primaryPurple = Color(0xFF4B3B8B);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header / Logo
                      Container(
                        height: 68,
                        width: 68,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF5F1FF),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.storefront_rounded,
                          size: 34,
                          color: Color(0xFFCCB6FF),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Selamat Datang',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF1E1E24),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Masuk untuk melanjutkan ke akun Anda',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade600,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 1. Login Nomor HP
                      Form(
                        key: _phoneFormKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              enabled: !_isLoading,
                              decoration: InputDecoration(
                                labelText: 'Nomor HP',
                                hintText: '81313795676',
                                prefixIcon: Padding(
                                  padding: const EdgeInsets.only(left: 12, right: 6),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedCountryCode,
                                      style: const TextStyle(
                                        color: Color(0xFFD6C2FF),
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                      items: const [
                                        DropdownMenuItem(value: '+62', child: Text('+62')),
                                        DropdownMenuItem(value: '+60', child: Text('+60')),
                                        DropdownMenuItem(value: '+65', child: Text('+65')),
                                      ],
                                      onChanged: _isLoading
                                          ? null
                                          : (val) {
                                              if (val != null) {
                                                setState(() => _selectedCountryCode = val);
                                              }
                                            },
                                    ),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFC8B2FA),
                                    width: 1.5,
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: primaryPurple,
                                    width: 1.8,
                                  ),
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: (value) {
                                final text = value?.trim() ?? '';
                                if (text.isEmpty) {
                                  return 'Masukkan nomor HP Anda';
                                }
                                if (!RegExp(r'^[0-9]{8,13}$').hasMatch(text)) {
                                  return 'Format nomor HP tidak valid';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 50,
                              child: FilledButton.icon(
                                onPressed: _isLoading ? null : _submitPhoneLogin,
                                icon: const Icon(
                                  Icons.phone_android_rounded,
                                  color: primaryPurple,
                                  size: 20,
                                ),
                                label: const Text(
                                  'Lanjutkan dengan Nomor HP',
                                  style: TextStyle(
                                    color: primaryPurple,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: FilledButton.styleFrom(
                                  backgroundColor: softPurple,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 2. Login User (Username / Email) & Password
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF8FF),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5DAFF)),
                        ),
                        child: Form(
                          key: _credentialFormKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextFormField(
                                controller: _userController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                enabled: !_isLoading,
                                decoration: InputDecoration(
                                  labelText: 'User / Email',
                                  hintText: 'Masukkan username atau email',
                                  filled: true,
                                  fillColor: Colors.white,
                                  prefixIcon: const Icon(
                                    Icons.person_outline_rounded,
                                    color: primaryPurple,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                validator: (value) {
                                  if ((value?.trim() ?? '').isEmpty) {
                                    return 'Masukkan username atau email';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submitUserPasswordLogin(),
                                enabled: !_isLoading,
                                decoration: InputDecoration(
                                  labelText: 'Password',
                                  hintText: 'Masukkan password',
                                  filled: true,
                                  fillColor: Colors.white,
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                    color: primaryPurple,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                    ),
                                    onPressed: () {
                                      setState(
                                        () => _obscurePassword = !_obscurePassword,
                                      );
                                    },
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                validator: (value) {
                                  final pass = value ?? '';
                                  if (pass.isEmpty) {
                                    return 'Masukkan password';
                                  }
                                  if (pass.length < 6) {
                                    return 'Password minimal 6 karakter';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                height: 48,
                                child: FilledButton.icon(
                                  onPressed:
                                      _isLoading ? null : _submitUserPasswordLogin,
                                  icon: const Icon(Icons.login_rounded, size: 20),
                                  label: const Text(
                                    'Masuk dengan User & Password',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: primaryPurple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Pembatas "atau masuk dengan"
                      Row(
                        children: [
                          Expanded(child: Divider(color: Colors.grey.shade300)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'atau masuk dengan',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: Colors.grey.shade300)),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // WhatsApp
                      _SocialLoginButton(
                        label: 'Lanjutkan dengan WhatsApp',
                        backgroundColor: const Color(0xFF25D366),
                        foregroundColor: Colors.white,
                        icon: const _BrandBadgeIcon(
                          text: 'WA',
                          bgColor: Colors.white,
                          textColor: Color(0xFF25D366),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(widget.onWhatsAppLogin),
                      ),
                      const SizedBox(height: 12),

                      // Google
                      _SocialLoginButton(
                        label: 'Lanjutkan dengan Google',
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF1E1E24),
                        borderColor: Colors.grey.shade300,
                        icon: const _BrandBadgeIcon(
                          text: 'G',
                          bgColor: Color(0xFF3B82F6),
                          textColor: Colors.white,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(widget.onGoogleLogin),
                      ),
                      const SizedBox(height: 12),

                      // Facebook
                      _SocialLoginButton(
                        label: 'Lanjutkan dengan Facebook',
                        backgroundColor: const Color(0xFF1877F2),
                        foregroundColor: Colors.white,
                        icon: const _BrandBadgeIcon(
                          text: 'f',
                          bgColor: Colors.white,
                          textColor: Color(0xFF1877F2),
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(widget.onFacebookLogin),
                      ),
                      const SizedBox(height: 12),

                      // TikTok
                      _SocialLoginButton(
                        label: 'Lanjutkan dengan TikTok',
                        backgroundColor: const Color(0xFF000000),
                        foregroundColor: Colors.white,
                        icon: const Icon(
                          Icons.music_note_rounded,
                          color: Color(0xFF25F4EE),
                          size: 22,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(widget.onTikTokLogin),
                      ),

                      const SizedBox(height: 22),
                      Text(
                        'Dengan masuk, Anda menyetujui Syarat & Ketentuan serta Kebijakan Privasi.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (_isLoading)
              Container(
                color: Colors.black.withValues(alpha: 0.15),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _SocialLoginButton extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;
  final Widget icon;
  final VoidCallback? onPressed;

  const _SocialLoginButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.onPressed,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          side: BorderSide(color: borderColor ?? backgroundColor),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
        ),
        child: Row(
          children: [
            icon,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 24),
          ],
        ),
      ),
    );
  }
}

class _BrandBadgeIcon extends StatelessWidget {
  final String text;
  final Color bgColor;
  final Color textColor;

  const _BrandBadgeIcon({
    required this.text,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}