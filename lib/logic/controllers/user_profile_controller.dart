// lib/logic/controllers/user_profile_controller.dart
import 'package:flutter/foundation.dart';
import 'package:matrix_sphere/data/repositories/user_profile_repository.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:matrix_sphere/services/profile_rtdb_service.dart';

class UserProfileController {
  final ProfileRtdbService _service;
  final UserProfileRepository _repository;

  UserProfileController({
    ProfileRtdbService? service,
    UserProfileRepository? repository,
  }) : _service = service ?? ProfileRtdbService(),
       _repository =
           repository ?? UserProfileRepository(service ?? ProfileRtdbService());

  String? resolveUid(String? targetUid) => _service.resolveUid(targetUid);

  Stream<UserProfileModel> watchProfile(String uid) {
    return _repository.streamProfile(uid).map((UserProfileModel profile) {
      debugPrint(
        '[UserProfileScreen] uid=${profile.uid} | points=${profile.points} | onTime=${profile.onTimeCount}',
      );
      return profile;
    });
  }
}
