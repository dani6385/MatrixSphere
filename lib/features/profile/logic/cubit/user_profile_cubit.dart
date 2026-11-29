// lib/logic/cubit/user_profile_state.dart
import '../../models/user_profile_model.dart';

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

  const UserProfileState({
    required this.status,
    this.profile,
    this.errorMessage,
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
}

