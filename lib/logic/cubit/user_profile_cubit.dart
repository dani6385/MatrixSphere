// lib/logic/cubit/user_profile_state.dart
import 'package:matrix_sphere/models/user_profile_model.dart';

enum UserProfileStatus {
  initial,
  loading,
  loaded,
  unauthenticated,
  error,
}

class UserProfileState {
  final UserProfileStatus status;
  final UserProfileModel? profile;
  final String? errorMessage;
  final bool isSaving;

  const UserProfileState({
    required this.status,
    this.profile,
    this.errorMessage,
    this.isSaving = false,
  });

  const UserProfileState.initial()
      : this(status: UserProfileStatus.initial);

  const UserProfileState.loading()
      : this(status: UserProfileStatus.loading);

  const UserProfileState.unauthenticated()
      : this(status: UserProfileStatus.unauthenticated);

  const UserProfileState.loaded(UserProfileModel profile)
      : this(status: UserProfileStatus.loaded, profile: profile);

  const UserProfileState.error(String message)
      : this(status: UserProfileStatus.error, errorMessage: message);

  UserProfileState copyWith({
    UserProfileStatus? status,
    UserProfileModel? profile,
    String? errorMessage,
    bool? isSaving,
  }) {
    return UserProfileState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      errorMessage: errorMessage ?? this.errorMessage,
      isSaving: isSaving ?? this.isSaving,
    );
  }
}