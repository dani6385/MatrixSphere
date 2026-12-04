// lib/ui/screens/user_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_core/shared_core.dart';
import 'package:shared_logics/shared_logics.dart';
import 'widgets/user_profile_appbar.dart';
import 'widgets/user_profile_body.dart';

class UserProfileScreen extends StatelessWidget {
  final String? targetUid;

  const UserProfileScreen({super.key, this.targetUid});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<UserProfileCubit>(
      create: (_) => UserProfileCubit()..watchProfile(targetUid),
      child: BlocBuilder<UserProfileCubit, UserProfileState>(
        builder: (context, state) {
          if (state.status == UserProfileStatus.unauthenticated) {
            return Scaffold(
              appBar: AppBar(title: const Text('Profil Pengguna')),
              body: const Center(
                child: Text(ProfileConstants.loginRequiredMessage),
              ),
            );
          }

          if (state.status == UserProfileStatus.error) {
            return Scaffold(
              appBar: AppBar(title: const Text('Profil Pekerja')),
              body: Center(
                child: Text(
                  'Gagal memuat profil: ${state.errorMessage ?? 'Terjadi kesalahan'}',
                ),
              ),
            );
          }

          final bool isLoading =
              state.status == UserProfileStatus.initial ||
              state.status == UserProfileStatus.loading ||
              state.profile == null;

          return Scaffold(
            appBar: UserProfileAppBar(profile: state.profile),
            body: UserProfileBody(isLoading: isLoading, profile: state.profile),
          );
        },
      ),
    );
  }
}
