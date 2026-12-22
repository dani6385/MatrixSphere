import 'package:flutter/material.dart';

import 'widgets/controller_app_bar.dart';
import 'widgets/controller_body.dart';
import 'widgets/controller_end_drawer.dart';
import 'widgets/controller_main_drawer.dart';

class ControllerScreen extends StatelessWidget {
  const ControllerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: ControllerAppBar(),
      drawer: ControllerMainDrawer(),
      endDrawer: ControllerEndDrawer(),
      body: ControllerBody(
        state: ControllerState(
          pppoeServerEnabled: true,
          hotspotEnabled: true,
          dhcpServerEnabled: true,
          natMasqueradeEnabled: true,
          bandwidthCapMbps: 150,
        ),
      ),
    );
  }
}
