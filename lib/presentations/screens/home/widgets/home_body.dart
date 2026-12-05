// lib/screens/home/widgets/home_body.dart

import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';

//import '../contents/featured_card.dart'; // Impor banner biru Anda
class HomeSectionCard extends StatelessWidget {
  final Widget child;

  const HomeSectionCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    );
  }
}

class HomeBody extends StatelessWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final VoidCallback? onOpenSystem;
  const HomeBody({
    super.key,
    this.actorScope = SystemActorScope.matrixSphere,
    this.currentSellerId,
    this.onOpenSystem,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom + 96;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset),
      children: [
        const HomeSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, Selamat Datang!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              // 1. BANNER BIRU UNGGULAN
              //const FeaturedCard(),
              SizedBox(height: 16),
              Text(
                'Ini adalah tampilan standar halaman utama (Home) Matrix Sphere. Silakan pilih menu di samping atau navigasi bawah untuk mulai menggunakan fitur lainnya.',
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        HomeSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Menu Cepat',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.system_security_update,
                  color: Colors.blue,
                ),
                title: const Text('Persetujuan (System)'),
                subtitle: const Text('Kelola daftar persetujuan toko'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenSystem,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
