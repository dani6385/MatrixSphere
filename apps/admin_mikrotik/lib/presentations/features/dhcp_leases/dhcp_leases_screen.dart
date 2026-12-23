import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/dhcp_leases_appbar.dart';
import 'widgets/dhcp_leases_body.dart';

class DhcpScreen extends StatelessWidget {
  const DhcpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: DhcpLeasesAppBar(),
      drawer: HomeMainDrawer(currentRoute: '/admin-mikrotik/dhcp-leases'),
      body: DhcpLeasesBody(leases: [],),
    );
  }
}
