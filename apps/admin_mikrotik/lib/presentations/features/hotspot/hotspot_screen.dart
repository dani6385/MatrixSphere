import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/hotspot_appbar.dart';
import 'widgets/hotspot_body.dart';

class HotspotScreen extends StatelessWidget {
  const HotspotScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: HotspotAppBar(),
      drawer: HomeMainDrawer(currentRoute: '/admin-mikrotik/hotspot'),
      body: HotspotBody(users: [],),
    );
  }
}
