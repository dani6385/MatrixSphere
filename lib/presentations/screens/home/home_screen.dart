import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
    unreadChatCount: 13,
    unreadNotificationCount: 3,
    onChatPressed: () {
      AppNavigation.pushTochating(context);
    },
    onNotificationPressed: () {
      AppNavigation.pushToNotification(context);
    },
  ),
      drawer: const HomeMainDrawer(),
      endDrawer: const HomeEndDrawer(),
      body: const HomeBody(),
    );
  }
}
