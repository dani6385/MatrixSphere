// lib/features/profile/widgets/user_profile_appbar.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:matrix_sphere/presentations/features/profile/edit_user_profile_screen.dart';
//import '../form/edit_profile_form_args.dart';

class UserProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  final UserProfileModel? profile;

  const UserProfileAppBar({super.key, this.profile});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final UserProfileModel? currentProfile = profile;

    return AppBar(
      title: const Text('Profil Pekerja'),
      actions: [
        if (currentProfile != null)
          IconButton(
            tooltip: 'Edit Profil',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              /*final EditProfileFormArgs args = EditProfileFormArgs.fromProfile(
                currentProfile,
              );*/
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditProfileScreen(
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
