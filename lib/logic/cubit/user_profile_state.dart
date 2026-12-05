// lib/logic/cubit/user_profile_cubit.dart
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/data/repositories/user_profile_repository.dart';
import 'package:matrix_sphere/logic/cubit/user_profile_cubit.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:matrix_sphere/services/profile_rtdb_service.dart';

class UserProfileCubit extends Cubit<UserProfileState> {
  final ProfileRtdbService _service;
  final UserProfileRepository _repository;
  StreamSubscription<UserProfileModel>? _subscription;

  UserProfileCubit({
    ProfileRtdbService? service,
    UserProfileRepository? repository,
  }) : _service = service ?? ProfileRtdbService(),
       _repository =
           repository ?? UserProfileRepository(service ?? ProfileRtdbService()),
       super(const UserProfileState.initial());

  void watchProfile(String? targetUid) {
    final String? uid = _service.resolveUid(targetUid);
    if (uid == null || uid.isEmpty) {
      emit(const UserProfileState.unauthenticated());
      return;
    }

    emit(const UserProfileState.loading());
    _subscription?.cancel();

    _subscription = _repository
        .streamProfile(uid)
        .listen(
          (UserProfileModel profile) {
            debugPrint(
              '[UserProfileCubit] uid=${profile.uid} | points=${profile.points} | onTime=${profile.onTimeCount}',
            );
            emit(UserProfileState.loaded(profile));
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('[UserProfileCubit] error=$error');
            emit(UserProfileState.error(error.toString()));
          },
        );
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }

  // Di dalam class UserProfileCubit extends Cubit<UserProfileState>
  Future<bool> saveProfile({
    required String uid,
    required String name,
    required String phone,
    required String address,
    required String department,
    required String role,
    required String employeeId,
    required String employmentStatus,
    required String startDate,
  }) async {
    if (uid.trim().isEmpty) return false;
    emit(state.copyWith(isSaving: true));
    try {
      await _repository.saveProfile(
        uid: uid,
        name: name,
        phone: phone,
        address: address,
        department: department,
        role: role,
        employeeId: employeeId,
        employmentStatus: employmentStatus,
        startDate: startDate,
        existingEmail: state.profile?.email,
        photoUrl: '',
        bannerUrl: '',
      );
      emit(state.copyWith(isSaving: false));
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          isSaving: false,
          status: UserProfileStatus.error,
          errorMessage: e.toString(),
        ),
      );
      return false;
    }
  }
}
