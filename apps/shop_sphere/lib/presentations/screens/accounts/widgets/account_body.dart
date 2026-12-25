// matrixsphere/apps/shop_sphere/lib/presentations/screens/accounts/widgets/account_body.dart
import 'package:flutter/material.dart';

class AccountBody extends StatelessWidget {
  final String fullName;
  final String username;
  final String role;
  final String email;
  final String phone;
  final String lastLogin;
  final String? shopUid;
  final String? shopId;
  final String? sellerEmployeeId;
  final String? matrixEmployeeId;
  final String? loginMethod;
  final VoidCallback? onEditProfile;
  final VoidCallback? onLogout;

  const AccountBody({
    super.key,
    this.fullName = 'Admin Matrix',
    this.username = 'admin_matrix',
    this.role = 'Administrator',
    this.email = 'admin@matrixsphere.local',
    this.phone = '+62 812-xxxx-xxxx',
    this.lastLogin = 'Hari ini, 18:30 WIB',
    this.shopUid,
    this.shopId,
    this.sellerEmployeeId,
    this.matrixEmployeeId,
    this.loginMethod,
    this.onEditProfile,
    this.onLogout,
  });

  bool _hasValue(String? v) => v != null && v.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final badges = <({String label, String value, Color color})>[
      if (_hasValue(matrixEmployeeId))
        (
          label: 'Matrix ID',
          value: matrixEmployeeId!.trim(),
          color: theme.colorScheme.primary,
        ),
      if (_hasValue(shopId))
        (
          label: 'Shop ID',
          value: shopId!.trim(),
          color: Colors.teal,
        ),
      if (_hasValue(sellerEmployeeId))
        (
          label: 'Seller Staff',
          value: sellerEmployeeId!.trim(),
          color: Colors.indigo,
        ),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kartu Header Profil
          Card(
            elevation: 0,
            color: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: theme.colorScheme.primary,
                    child: Text(
                      fullName.isNotEmpty ? fullName[0].toUpperCase() : 'A',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fullName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.12,
                                ),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                role,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            for (final badge in badges)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: badge.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: badge.color.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  '${badge.label}: ${badge.value}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: badge.color,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Informasi Akun
          Text(
            'Informasi Akun',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: theme.dividerColor.withValues(alpha: 0.5),
              ),
            ),
            child: Column(
              children: [
                if (_hasValue(shopUid)) ...[
                  _buildInfoTile(
                    Icons.fingerprint,
                    'Shop UID (Identitas Utama)',
                    shopUid!.trim(),
                  ),
                  const Divider(height: 1),
                ],
                _buildInfoTile(Icons.person_outline, 'Username', username),
                const Divider(height: 1),
                _buildInfoTile(Icons.email_outlined, 'Email', email),
                const Divider(height: 1),
                _buildInfoTile(Icons.phone_outlined, 'Nomor Telepon', phone),
                const Divider(height: 1),
                if (_hasValue(loginMethod)) ...[
                  _buildInfoTile(
                    Icons.login,
                    'Metode Login',
                    loginMethod!.trim(),
                  ),
                  const Divider(height: 1),
                ],
                _buildInfoTile(Icons.access_time, 'Login Terakhir', lastLogin),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Tombol Aksi
          if (onEditProfile != null) ...[
            FilledButton.icon(
              onPressed: onEditProfile,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profil'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: onLogout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text(
              'Keluar dari Sesi',
              style: TextStyle(color: Colors.red),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              side: const BorderSide(color: Colors.red),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, size: 22),
      title: Text(
        label,
        style: const TextStyle(fontSize: 12, color: Colors.grey),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}
