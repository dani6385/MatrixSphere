import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/interface_app_bar.dart';
import 'widgets/interface_body.dart';

class InterfaceScreen extends StatelessWidget {
  const InterfaceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: InterfaceAppBar(),
      drawer: HomeMainDrawer(currentRoute: '/admin-mikrotik/interfaces'),
      body: InterfaceBody(interfaces: [],),
    );
  }
}
