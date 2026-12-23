import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/pppoe_appbar.dart';
import 'widgets/pppoe_body.dart';

class PPPoEScreen extends StatelessWidget {
  const PPPoEScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PppoeAppBar(),
      drawer: const HomeMainDrawer(currentRoute: '/admin-mikrotik/pppoe'),
      body: PppoeBody(sessions: [],),
    );
  }
}
