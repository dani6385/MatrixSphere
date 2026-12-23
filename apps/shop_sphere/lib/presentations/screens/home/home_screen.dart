import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const HomeAppBar(title: 'Home'),
      drawer: const HomeMainDrawer(currentUid: '',),
      endDrawer: HomeEndDrawer(
        userName: 'Dani Nurjaman',
        memberTier: 'Gold Member',
        walletBalance: 'Rp 250.000',
        coins: 450,
        pendingOrdersCount: 2,
        onLogout: () {
          // Hapus sesi / MatrixSessionAuth lalu arahkan ke login
          context.go('/login');
        },
      ),
      body: const HomeBody(
        metrics: MikrotikMetrics(
          cpuLoad: '14%',
          memoryUsage: '62 / 256 MB',
          uptime: '18d 04h',
          activePppoe: 42,
          activeHotspot: 19,
          rxRate: '85 Mbps',
          txRate: '41 Mbps',
        ),
      ),
    );
  }
}
