import 'package:flutter/material.dart';

import 'widgets/home_app_bar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
  appBar: HomeAppBar(
    title: 'Client Connect',
    subtitle: 'Sinkronisasi & Manajemen Klien',
    unreadNotifications: 3,
  ),
  drawer: HomeMainDrawer(
    seller: SellerDrawerProfile(
      storeName: 'Toko Utama Seller',
      sellerName: 'Akun Seller Aktif',
      bannerUrl: null, // isi URL atau pakai bannerAsset
      avatarUrl: null, // isi URL atau pakai avatarAsset
      isVerified: true,
    ),
  ),
  endDrawer: HomeEndDrawer(
    user: UserDrawerProfile(
      fullName: 'Dani Nurjaman',
      email: 'user@example.com',
      roleLabel: 'Client Connect User',
      bannerUrl: null,
      avatarUrl: null,
    ),
  ),
  body: HomeBody(
    summary: ClientConnectSummary(
      activeClients: 24,
      pendingRequests: 3,
      connectedSessions: 19,
    ),
  ),
)
;
  }
}
