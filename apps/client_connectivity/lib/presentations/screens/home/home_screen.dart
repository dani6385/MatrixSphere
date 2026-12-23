import 'package:flutter/material.dart';

import 'data/home_data.dart';
import 'widgets/home_app_bar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final info = HomeDummyData.networkInfo;

    return Scaffold(
      appBar: HomeAppBar(
        title: 'Client Connectivity',
        subtitle: info.ssid,
        connectionState: info.state,
        onRefreshTap: () {},
      ),
      drawerEnableOpenDragGesture: false,
      drawer: HomeMainDrawer(
        router: HomeDummyData.routerProfile,
        onNavigate: (route) {
          // contoh: context.go(route);
        },
      ),
      endDrawerEnableOpenDragGesture: false,
      endDrawer: HomeEndDrawer(
        user: HomeDummyData.userProfile,
        onLogoutTap: () {
          // contoh: logout sesi MikroTik & kembali ke login
        },
      ),
      body: HomeBody(
        info: HomeDummyData.networkInfo,
        onToggleConnection: () {},
        onVoucherLoginTap: () {},
      ),
    );
  }
}
