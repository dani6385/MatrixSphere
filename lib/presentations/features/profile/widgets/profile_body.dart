import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfileBody extends StatelessWidget {
  final User? user;
  final Map<String, dynamic> profileData;
  final VoidCallback? onEditProfile;
  final VoidCallback? onLogout;

  const ProfileBody({
    super.key,
    required this.user,
    required this.profileData,
    this.onEditProfile,
    this.onLogout,
  });

  String _readString(List<String> keys, {String fallback = '-'}) {
    for (final key in keys) {
      final val = profileData[key];
      if (val is String && val.trim().isNotEmpty) {
        return val.trim();
      }
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final username = _readString(['username'], fallback: 'Belum diatur');
    final phone = _readString(
      ['phoneNumber', 'phone', 'wa'],
      fallback: user?.phoneNumber ?? 'Belum diatur',
    );
    final address = _readString(
      ['address', 'alamat'],
      fallback: 'Belum ada alamat tersimpan',
    );
    final bio = _readString(
      ['bio', 'note'],
      fallback: 'Belum ada bio',
    );

    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.alternate_email,
                  label: 'Username',
                  value: username,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user?.email ?? '-',
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Nomor Telepon / WA',
                  value: phone,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: address,
                ),
                const Divider(height: 1),
                _InfoTile(
                  icon: Icons.info_outline,
                  label: 'Bio',
                  value: bio,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (onEditProfile != null)
            SizedBox(
              height: 48,
              child: ElevatedButton.icon(
                onPressed: onEditProfile,
                icon: const Icon(Icons.edit),
                label: const Text('Edit Profil'),
              ),
            ),
          if (onLogout != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: OutlinedButton.icon(
                onPressed: onLogout,
                icon: Icon(Icons.logout, color: Colors.red.shade700),
                label: Text(
                  'Keluar dari Akun',
                  style: TextStyle(color: Colors.red.shade700),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(
        label,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      subtitle: Text(
        value,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
      ),
    );
  }
}