import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/nat_appbar.dart';
import 'widgets/nat_body.dart';

class NatScreen extends StatelessWidget {
  const NatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: NatAppBar(),
      drawer: const HomeMainDrawer(currentRoute: '/admin-mikrotik/nat'),
      body: NatBody(rules: [],),
    );
  }
}
