import 'package:flutter/material.dart';

import 'widgets/summary_appbar.dart';
import 'widgets/summary_body.dart';
import 'widgets/summary_enddrawer.dart';
import 'widgets/summary_maindrawer.dart';

class SummaryScreen extends StatelessWidget {
  const SummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SummaryAppBar(title: 'Summary'),
      drawer: const SummaryMainDrawer(),
      endDrawer: const SummaryEndDrawer(),
      body: SummaryBody(sellers: [], recommendations: []),
    );
  }
}
