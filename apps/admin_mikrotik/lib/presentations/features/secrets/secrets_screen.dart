import 'package:admin_mikrotik/presentations/screens/home/widgets/home_main_drawer.dart';
import 'package:flutter/material.dart';

import 'widgets/secrets_appbar.dart';
import 'widgets/secrets_body.dart';

class SecretScreen extends StatelessWidget {
  const SecretScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SecretsAppBar(),
      drawer: const HomeMainDrawer(currentRoute: '/admin-mikrotik/secrets'),
      body: SecretsBody(secrets: []),
    );
  }
}
