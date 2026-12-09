import 'package:flutter/material.dart';

class ProfileUnauthenticatedView extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onLogin;

  const ProfileUnauthenticatedView({
    super.key,
    required this.onBack,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, topPadding + 16, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: onBack,
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const Spacer(),
          const Icon(Icons.person_off_outlined, size: 52),
          const SizedBox(height: 12),
          const Text(
            'Anda belum masuk ke akun Shop Sphere.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: onLogin,
            icon: const Icon(Icons.login_rounded),
            label: const Text('Masuk / Login'),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}