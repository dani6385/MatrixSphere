import 'package:flutter/material.dart';
import 'package:matrix_sphere/core/constants/login_constants.dart';
import 'package:matrix_sphere/logic/controllers/login_controller.dart';
import 'package:matrix_sphere/models/login_auth_method.dart';
import 'package:matrix_sphere/ui/login_styles.dart';
import 'package:matrix_sphere/utils/login_validators.dart';
import 'package:matrix_sphere/widgets/provider_badge.dart';
import 'package:seller_sphere/config/login_config.dart';

import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

class SellerLoginBody extends StatelessWidget {
  final bool isBusy;
  final bool isLoadingGoogle;
  final bool isLoadingFacebook;
  final bool isLoadingInstagram;
  final bool isLoadingWhatsapp;
  final bool isLoadingTiktok;
  final bool isLoadingPhone;
  final LoginController controller;
  final VoidCallback onSubmitEmailPassword;
  final VoidCallback onSubmitGoogle;
  final VoidCallback onSubmiFacebook;
  final VoidCallback onSubmiInstagram;
  final VoidCallback onSubmiWhatsapp;
  final VoidCallback onSubmiTiktok;
  final VoidCallback onSubmiPhone;

  const SellerLoginBody({
    super.key,
    required this.isBusy,
    required this.isLoadingGoogle,
    required this.isLoadingFacebook,
    required this.isLoadingInstagram,
    required this.isLoadingWhatsapp,
    required this.isLoadingTiktok,
    required this.isLoadingPhone,
    required this.controller,
    required this.onSubmitEmailPassword,
    required this.onSubmitGoogle,
    required this.onSubmiFacebook,
    required this.onSubmiInstagram,
    required this.onSubmiWhatsapp,
    required this.onSubmiTiktok,
    required this.onSubmiPhone,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBusy = controller.isBusy;
    final savedHint = controller.savedEmailHint;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: LoginConfig.maxFormWidth,
            ),
            child: Form(
              key: controller.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_person_rounded,
                      size: 40,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    LoginConstants.title,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    LoginConstants.subtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.grey.shade600,
                    ),
                  ),
                  if (savedHint != null && savedHint.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: Colors.blue.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        '${LoginConstants.savedSessionPrefix}$savedHint',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: Colors.blue.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: controller.identifierController,
                    enabled: !isBusy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: LoginStyles.inputDecoration(
                      label: LoginConstants.emailLabel,
                      hint: LoginConstants.emailHint,
                      prefixIcon: Icons.email_outlined,
                    ),
                    validator: LoginValidators.validateEmail,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: controller.passwordController,
                    enabled: !isBusy,
                    obscureText: controller.obscurePassword,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => onSubmitEmailPassword(),
                    decoration: LoginStyles.inputDecoration(
                      label: LoginConstants.passwordLabel,
                      hint: LoginConstants.passwordHint,
                      prefixIcon: Icons.key_outlined,
                      suffixIcon: IconButton(
                        onPressed: controller.togglePasswordVisibility,
                        icon: Icon(
                          controller.obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => LoginValidators.validatePassword(
                      value,
                      minLength: LoginConfig.minPasswordLength,
                    ),
                  ),
                  const SizedBox(height: 20),
                  AwakenButton(
                    label: LoginConstants.submitLabel,
                    isLoading:
                        controller.activeMethod == LoginAuthMethod.credentials,
                    onPressed: isBusy ? null : onSubmitEmailPassword,
                    icon: const Icon(Icons.login_rounded, color: Colors.white),
                  ),
                  if (LoginConfig.enableGoogleLogin) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.grey.shade400)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            LoginConstants.dividerLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.grey.shade400)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    AwakenButton(
                      label: LoginConstants.googleLabel,
                      isLoading:
                          controller.activeMethod == LoginAuthMethod.google,
                      onPressed: isBusy ? null : onSubmitGoogle,
                      primaryColor: LoginStyles.googlePrimaryColor,
                      glowColor: LoginStyles.googleGlowColor,
                      icon: const ProviderBadge(
                        text: 'G',
                        backgroundColor: Colors.white,
                        textColor: LoginStyles.googlePrimaryColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
