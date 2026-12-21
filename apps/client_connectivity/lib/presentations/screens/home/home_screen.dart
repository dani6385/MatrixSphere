// D:/matrixsphere/apps/client_connectivity/lib/features/home/home_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatefulWidget {
  final String currentRoute;

  const HomeScreen({
    super.key,
    this.currentRoute = '/home',
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isConnected = true;
  int _refreshSeed = 0;

  void _handleRefresh() {
    setState(() {
      _refreshSeed++;
      _isConnected = true;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Sesi MikroTik disinkronkan (snapshot #$_refreshSeed).',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _handleNavigate(String route) {
    if (route == widget.currentRoute) return;

    try {
      context.go(route);
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Rute "$route" belum terdaftar di router.')),
      );
    }
  }

  Future<void> _handleLogout() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sesi berhasil keluar.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal keluar sesi: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        hotspotName: 'MT-RumahOnline-5G',
        routerIdentity: 'MikroTik RB750Gr3',
        isConnected: _isConnected,
        onRefresh: _handleRefresh,
      ),
      drawer: HomeMainDrawer(
        currentRoute: widget.currentRoute,
        onNavigate: _handleNavigate,
        onLogout: _handleLogout,
      ),
      endDrawer: const HomeEndDrawer(),
      body: KeyedSubtree(
        key: ValueKey<int>(_refreshSeed),
        child: const HomeBody(),
      ),
    );
  }
}
