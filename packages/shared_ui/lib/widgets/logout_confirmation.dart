import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

class LogoutCard extends StatelessWidget {
  final VoidCallback? onLogoutSuccess;

  const LogoutCard({
    super.key,
    this.onLogoutSuccess,
  });

  static Future<void> handleSignOut(
    BuildContext context, {
    VoidCallback? onLogoutSuccess,
  }) async {
    final logger = Logger();
    try {
      await FirebaseAuth.instance.signOut();
      logger.i('Berhasil logout dari akun.');

      if (!context.mounted) return;
      onLogoutSuccess?.call();
    } catch (e) {
      logger.e('Gagal melakukan logout: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar akun: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  static void showConfirmation(
    BuildContext context, {
    VoidCallback? onLogoutSuccess,
  }) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Keluar'),
        content: const Text('Apakah Anda yakin ingin keluar dari akun ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(dialogContext);
              await handleSignOut(
                context,
                onLogoutSuccess: onLogoutSuccess,
              );
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.red.withValues(alpha: 0.25)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.logout, color: Colors.red),
        ),
        title: const Text(
          'Logout',
          style: TextStyle(fontWeight: FontWeight.w600, color: Colors.red),
        ),
        subtitle: const Text(
          'Keluar dari sesi akun aktif pada aplikasi.',
          style: TextStyle(fontSize: 12),
        ),
        trailing: const Icon(Icons.chevron_right, color: Colors.red),
        onTap: () => showConfirmation(
          context,
          onLogoutSuccess: onLogoutSuccess,
        ),
      ),
    );
  }
}