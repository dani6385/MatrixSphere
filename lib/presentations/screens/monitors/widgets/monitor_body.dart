import 'package:flutter/material.dart';

class MonitorBody extends StatelessWidget {
  const MonitorBody({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pemantauan Langsung',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tekan ikon kiri atas untuk membuka drawer monitor (banner & foto monitor), '
                    'atau ikon kanan atas untuk membuka end drawer (banner & foto menu).',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
