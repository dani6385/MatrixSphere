import 'package:flutter/material.dart';

import 'widgets/system_appbar.dart';
import 'widgets/system_body.dart';
import 'widgets/system_enddrawer.dart';
import 'widgets/system_maindrawer.dart';

class SystemScreen extends StatelessWidget {
  const SystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: SystemAppBar(title: 'Sistem'),
      drawer: SystemMainDrawer(),
      endDrawer: SystemEndDrawer(),
      body: SystemBody(),
    );
  }
}
