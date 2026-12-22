import 'package:flutter/material.dart';

import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: HomeAppBar(title: 'Home'),
      drawer: HomeMainDrawer(),
      endDrawer: HomeEndDrawer(),
      body: HomeBody(),
    );
  }
}
