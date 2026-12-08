import 'package:flutter/material.dart';

class ShopLoginScreen extends StatefulWidget {
  final Future<void> Function(String phoneNumber)? onPhoneLogin;
  final Future<void> Function()? onGoogleLogin;
  final Future<void> Function()? onFacebookLogin;
  final Future<void> Function()? onWhatsAppLogin;
  final Future<void> Function()? onTikTokLogin;

  const ShopLoginScreen({
    super.key,
    this.onPhoneLogin,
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
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  String _selectedCountryCode = '+62';
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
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
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final raw = _phoneController.text.trim().replaceFirst(RegExp(r'^0+'), '');
    final fullPhone = '$_selectedCountryCode$raw';
    _handleAuthAction(
      widget.onPhoneLogin != null ? () => widget.onPhoneLogin!(fullPhone) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header / Logo
                      Container(
                        height: 64,
                        width: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          size: 34,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Selamat Datang',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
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
                      const SizedBox(height: 28),

                      // Form Input Nomor HP (Phone Number)
                      Form(
                        key: _formKey,
                        child: TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          enabled: !_isLoading,
                          decoration: InputDecoration(
                            labelText: 'Nomor HP',
                            hintText: '81234567890',
                            prefixIcon: Padding(
                              padding: const EdgeInsets.only(left: 12, right: 8),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedCountryCode,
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
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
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
                      ),
                      const SizedBox(height: 14),

                      // Tombol Utama: Lanjutkan dengan Nomor HP (SMS OTP)
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _isLoading ? null : _submitPhoneLogin,
                          icon: const Icon(Icons.phone_android_rounded),
                          label: const Text(
                            'Lanjutkan dengan Nomor HP',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                          ),
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 24),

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
                      const SizedBox(height: 20),

                      // 1. Tombol WhatsApp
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

                      // 2. Tombol Google
                      _SocialLoginButton(
                        label: 'Lanjutkan dengan Google',
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black87,
                        borderColor: Colors.grey.shade300,
                        icon: const _BrandBadgeIcon(
                          text: 'G',
                          bgColor: Color(0xFF4285F4),
                          textColor: Colors.white,
                        ),
                        onPressed: _isLoading
                            ? null
                            : () => _handleAuthAction(widget.onGoogleLogin),
                      ),
                      const SizedBox(height: 12),

                      // 3. Tombol Facebook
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

                      // 4. Tombol TikTok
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

                      const SizedBox(height: 24),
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

            // Overlay Loading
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
            borderRadius: BorderRadius.circular(12),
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
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 24), // Penyeimbang posisi teks di tengah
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