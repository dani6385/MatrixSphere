import 'package:flutter/material.dart';

import 'widgets/account_appbar.dart';
import 'widgets/account_body.dart';
import 'widgets/account_end_drawer.dart';
import 'widgets/account_main_drawer.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AccountAppBar(
        onRefresh: () {},
        onEditProfile: () {},
      ),
      drawer: AccountMainDrawer(
        onLogout: () {},
      ),
      endDrawer: AccountEndDrawer(
        onNotificationsChanged: (val) {},
        onBiometricChanged: (val) {},
        onChangePassword: () {},
        onClearCache: () {},
      ),
      body: AccountBody(
        onEditProfile: () {},
        onLogout: () {},
      ),
    );
  }
}
