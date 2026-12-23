import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/bridge_app_bar.dart';
import 'widgets/bridge_body.dart';


class BridgeScreen extends StatelessWidget {
  const BridgeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: BridgeAppBar(),
      drawer: HomeMainDrawer(currentRoute: '/admin-mikrotik/bridge'),
      body: BridgeBody(bridges: [],),
    );
  }
}
