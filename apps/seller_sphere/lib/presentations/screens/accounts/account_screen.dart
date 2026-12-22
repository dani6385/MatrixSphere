import 'package:flutter/material.dart';

import 'widgets/account_app_bar.dart';
import 'widgets/account_body.dart';
import 'widgets/account_end_drawer.dart';
import 'widgets/account_main_drawer.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: AccountAppBar(),
      drawer: AccountMainDrawer(),
      endDrawer: AccountEndDrawer(),
      body: AccountBody(),
    );
  }
}
