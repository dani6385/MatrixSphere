import 'package:flutter/material.dart';

import '../data/registration_data.dart';

class RegistrationAppBar extends StatelessWidget
    implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onBack;

  const RegistrationAppBar({
    super.key,
    this.title = RegistrationData.appBarTitle,
    this.onBack,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return AppBar(
      title: Text(title),
      centerTitle: true,
      elevation: 0,
      leading: onBack != null
          ? IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
              onPressed: onBack,
            )
          : (canPop ? null : const SizedBox.shrink()),
    );
  }
}
