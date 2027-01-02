import 'package:flutter/material.dart';

class ProfileForm extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final TextEditingController displayNameController;
  final TextEditingController? usernameController;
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
    this.usernameController,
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
    final canEditName = enabled && canEditPersonal;
    // Role & Divisi tidak pernah boleh diedit dari profil pribadi (read-only).
    final canEditEmail = enabled && canEditPersonal;
    final canEditPhone = enabled && canEditPersonal;
    final canEditBio = enabled && canEditPersonal;

    InputDecoration fieldDecoration({
      required String label,
      required IconData icon,
      required bool editable,
      String? hint,
    }) {
      return InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        suffixIcon: editable
            ? null
            : Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: colorScheme.onSurfaceVariant,
              ),
        filled: true,
        fillColor: editable
            ? colorScheme.surfaceContainerLow
            : colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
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
            enabled: canEditName,
            textInputAction: TextInputAction.next,
            decoration: fieldDecoration(
              label: 'Nama Lengkap',
              icon: Icons.person_outline_rounded,
              editable: canEditName,
            ),
            validator: (val) {
              if (!canEditName) return null;
              return (val == null || val.trim().isEmpty)
                  ? 'Nama lengkap wajib diisi'
                  : null;
            },
          ),
          if (usernameController != null) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: usernameController,
              enabled: canEditName,
              textInputAction: TextInputAction.next,
              decoration: fieldDecoration(
                label: 'Username Login',
                icon: Icons.alternate_email_rounded,
                editable: canEditName,
                hint: 'contoh: dani.matrix',
              ),
              validator: (val) {
                if (!canEditName) return null;
                final cleaned = (val ?? '')
                    .trim()
                    .toLowerCase()
                    .replaceFirst(RegExp(r'^@+'), '');
                if (cleaned.isEmpty) return null;
                if (cleaned.length < 3 || cleaned.length > 20) {
                  return 'Username harus 3–20 karakter';
                }
                if (!RegExp(r'^[a-z0-9._]+$').hasMatch(cleaned)) {
                  return 'Hanya huruf kecil, angka, titik (.), atau garis bawah (_)';
                }
                return null;
              },
            ),
            const SizedBox(height: 4),
            Text(
              'Digunakan untuk login pengganti UID (index: usernames/<username> → uid).',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Informasi Akses (Hanya Baca)',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: const Icon(Icons.badge_outlined, size: 16),
                      label: Text(
                        'Role: ${roleController.text.trim().isEmpty ? '-' : roleController.text.trim()}',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    Chip(
                      avatar: const Icon(Icons.groups_outlined, size: 16),
                      label: Text(
                        divisionController.text.trim().isEmpty
                            ? 'Divisi: -'
                            : divisionController.text.trim(),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Role & divisi dikelola khusus oleh Divisi 18 (Manager) melalui halaman Work List / Management.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: emailController,
            enabled: canEditEmail,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.emailAddress,
            decoration: fieldDecoration(
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              editable: canEditEmail,
            ),
            validator: (val) {
              if (!canEditEmail) return null;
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
            enabled: canEditPhone,
            textInputAction: TextInputAction.next,
            keyboardType: TextInputType.phone,
            decoration: fieldDecoration(
              label: 'No. Telepon / WhatsApp',
              icon: Icons.phone_outlined,
              editable: canEditPhone,
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: bioController,
            enabled: canEditBio,
            maxLines: 3,
            decoration: fieldDecoration(
              label: 'Bio / Catatan',
              icon: Icons.notes_rounded,
              editable: canEditBio,
              hint: 'Deskripsi singkat tugas atau status kerja',
            ),
          ),
        ],
      ),
    );
  }
}
