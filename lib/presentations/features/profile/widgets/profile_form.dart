import 'package:flutter/material.dart';

class ProfileForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController displayNameController;
  final TextEditingController roleController;
  final TextEditingController divisionController;
  final TextEditingController emailController;
  final TextEditingController phoneController;
  final TextEditingController bioController;
  final bool enabled;
  final bool canEditPersonal;
  final bool canEditOrganization;

  const ProfileForm({
    super.key,
    required this.formKey,
    required this.displayNameController,
    required this.roleController,
    required this.divisionController,
    required this.emailController,
    required this.phoneController,
    required this.bioController,
    this.enabled = true,
    this.canEditPersonal = false,
    this.canEditOrganization = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    InputDecoration fieldDecoration({
      required String label,
      required IconData icon,
      String? hint,
    }) {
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
            'Informasi Akun',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: displayNameController,
            enabled: enabled && canEditPersonal,
            textInputAction: TextInputAction.next,
            decoration: fieldDecoration(
              label: 'Nama Lengkap',
              icon: Icons.person_outline_rounded,
            ),
            validator: (val) => (val == null || val.trim().isEmpty)
                ? 'Nama lengkap wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: roleController,
                  enabled: enabled && canEditOrganization,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration(
                    label: 'Role',
                    icon: Icons.badge_outlined,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: divisionController,
                  enabled: enabled && canEditOrganization,
                  textInputAction: TextInputAction.next,
                  decoration: fieldDecoration(
                    label: 'Divisi',
                    icon: Icons.groups_outlined,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: emailController,
            enabled: enabled && canEditPersonal,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration(
              label: 'Email',
              icon: Icons.mail_outline_rounded,
            ),
            validator: (val) {
              final trimmed = val?.trim() ?? '';
              if (trimmed.isEmpty) return null;
              final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
              return regex.hasMatch(trimmed)
                  ? null
                  : 'Format email tidak valid';
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: phoneController,
            enabled: enabled && canEditPersonal,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.phone,
            decoration: fieldDecoration(
              label: 'No. Telepon / WhatsApp',
              icon: Icons.phone_outlined,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: bioController,
            enabled: enabled && canEditPersonal,
            maxLines: 3,
            decoration: fieldDecoration(
              label: 'Bio / Catatan',
              icon: Icons.notes_rounded,
              hint: 'Deskripsi singkat tugas atau status kerja',
            ),
          ),
        ],
      ),
    );
  }
}
