// lib/logic/controllers/user_profile_controller.dart
import 'package:flutter/foundation.dart';
import 'package:shared_data/shared_data.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_services/shared_services.dart';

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
