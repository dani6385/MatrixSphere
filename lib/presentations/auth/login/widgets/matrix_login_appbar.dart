import 'package:flutter/material.dart';

class MatrixLoginAppBar extends StatelessWidget {
  final String title;
  final String subtitle;

  const MatrixLoginAppBar({
    super.key,
    this.title = 'Masuk',
    this.subtitle = 'Silahkan Masuk di Lingkungan Matrix Sphere',
  });

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;

    return Column(
      children: [
        Icon(Icons.account_balance_rounded, size: 64, color: primaryColor),
        const SizedBox(height: 12),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
