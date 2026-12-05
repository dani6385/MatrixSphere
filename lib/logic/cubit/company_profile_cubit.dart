// lib/logic/cubit/company_profile_cubit.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/company_profile_logic.dart';
import 'package:matrix_sphere/logic/cubit/company_profile_state.dart';

import 'package:matrix_sphere/models/company_profile_model.dart';
import 'package:matrix_sphere/services/company_service.dart';

class CompanyProfileCubit extends Cubit<CompanyProfileState> {
  final CompanyService _companyService;
  final CompanyProfileLogic _logic;
  StreamSubscription<CompanyProfileModel>? _subscription;

  CompanyProfileCubit({
    CompanyService? companyService,
    CompanyProfileLogic? logic,
  })  : _companyService = companyService ?? CompanyService(),
        _logic = logic ?? CompanyProfileLogic(),
        super(const CompanyProfileState.initial());

  Future<void> initProfile() async {
    _logic.logScreenOpen('company_profile');
    emit(state.copyWith(status: CompanyProfileStatus.loading));

    try {
      final bool adminStatus = await _logic.isAdmin();
      emit(state.copyWith(isAdmin: adminStatus));
    } catch (_) {
      // Abaikan jika pengecekan admin gagal; default tetap false
    }

    watchCompanyProfile();
  }

  void watchCompanyProfile() {
    emit(state.copyWith(status: CompanyProfileStatus.loading));
    _subscription?.cancel();

    _subscription = _companyService.watchCompanyBundle().listen(
      (CompanyProfileModel company) {
        emit(
          state.copyWith(
            status: CompanyProfileStatus.loaded,
            company: company,
          ),
        );
      } as void Function(CompanyProfileBundle event)?,
      onError: (Object error, StackTrace stackTrace) {
        emit(
          state.copyWith(
            status: CompanyProfileStatus.error,
            errorMessage: error.toString(),
          ),
        );
      },
    ) as StreamSubscription<CompanyProfileModel>?;
  }

  void navigateToEdit(BuildContext context) {
    _logic.navigateToEdit(context);
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}