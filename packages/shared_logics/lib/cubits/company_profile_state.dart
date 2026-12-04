// lib/logic/cubit/company_profile_state.dart
import 'package:shared_models/shared_models.dart';

enum CompanyProfileStatus {
  initial,
  loading,
  loaded,
  error,
}

class CompanyProfileState {
  final CompanyProfileStatus status;
  final CompanyProfileModel? company;
  final bool isAdmin;
  final String? errorMessage;

  const CompanyProfileState({
    required this.status,
    this.company,
    this.isAdmin = false,
    this.errorMessage,
  });

  const CompanyProfileState.initial()
      : this(status: CompanyProfileStatus.initial);

  CompanyProfileState copyWith({
    CompanyProfileStatus? status,
    CompanyProfileModel? company,
    bool? isAdmin,
    String? errorMessage,
  }) {
    return CompanyProfileState(
      status: status ?? this.status,
      company: company ?? this.company,
      isAdmin: isAdmin ?? this.isAdmin,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}