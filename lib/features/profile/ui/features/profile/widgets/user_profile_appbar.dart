// lib/features/profile/widgets/user_profile_appbar.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/features/profile/edit_profile.dart';
import 'package:matrix_sphere/features/profile/models/user_profile_model.dart';
import '../form/edit_profile_form_args.dart';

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
              final EditProfileFormArgs args = EditProfileFormArgs.fromProfile(
                currentProfile,
              );
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditProfileScreen(
                    uid: args.uid,
                    initialName: args.initialName,
                    initialEmployeeId: args.initialEmployeeId,
                    initialEmail: args.initialEmail,
                    initialPhone: args.initialPhone,
                    initialDepartment: args.initialDepartment,
                    initialRole: args.initialRole,
                    initialEmploymentStatus: args.initialEmploymentStatus,
                    initialAddress: args.initialAddress,
                    initialStartDate: args.initialStartDate,
                    initialPhotoUrl: args.initialPhotoUrl,
                    initialBannerUrl: args.initialBannerUrl,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
