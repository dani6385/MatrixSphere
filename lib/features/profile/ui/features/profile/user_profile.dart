// lib/ui/screens/user_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/features/profile/core/constants/profile_constants.dart';
import 'package:matrix_sphere/features/profile/logic/controllers/user_profile_controller.dart';
import 'package:matrix_sphere/features/profile/models/user_profile_model.dart';
import '../../features/profile/widgets/user_profile_appbar.dart';
import '../../features/profile/widgets/user_profile_body.dart';

class UserProfileScreen extends StatefulWidget {
  final String? targetUid;

  const UserProfileScreen({super.key, this.targetUid});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  late final UserProfileController _controller;
  String? _uid;
  Stream<UserProfileModel>? _profileStream;

  @override
  void initState() {
    super.initState();
    _controller = UserProfileController();
    _uid = _controller.resolveUid(widget.targetUid);
    if (_uid != null && _uid!.isNotEmpty) {
      _profileStream = _controller.watchProfile(_uid!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String? uid = _uid;
    final Stream<UserProfileModel>? stream = _profileStream;

    if (uid == null || uid.isEmpty || stream == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profil Pengguna')),
        body: const Center(child: Text(ProfileConstants.loginRequiredMessage)),
      );
    }

    return StreamBuilder<UserProfileModel>(
      stream: stream,
      builder: (context, snapshot) {
        final UserProfileModel? profile = snapshot.data;
        final bool isLoading =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;

        return Scaffold(
          appBar: UserProfileAppBar(profile: profile),
          body: profile == null
              ? const Center(child: CircularProgressIndicator())
              : UserProfileBody(
                  isLoading: isLoading,
                  uid: profile.uid,
                  displayName: profile.displayName,
                  photoUrl: profile.photoUrl,
                  bannerUrl: profile.bannerUrl,
                  role: profile.role,
                  department: profile.department,
                  employmentStatus: profile.employmentStatus,
                  startDateDisplay: profile.startDateDisplay,
                  employeeId: profile.employeeId,
                  email: profile.email,
                  phone: profile.phone,
                  address: profile.address,
                ),
        );
      },
    );
  }
}
