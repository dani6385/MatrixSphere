import 'package:flutter/material.dart';

import 'widgets/monitor_appbar.dart';
import 'widgets/monitor_body.dart';
import 'widgets/monitor_enddrawer.dart';
import 'widgets/monitor_maindrawer.dart';

class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: MonitorAppBar(title: 'Monitor'),
      drawer: MonitorMainDrawer(),
      endDrawer: MonitorEndDrawer(),
      body: MonitorBody(),
    );
  }
}
