// lib/ui/features/company/company_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/company_profile_logic.dart';
import 'package:matrix_sphere/logic/cubit/company_profile_cubit.dart';
import 'package:matrix_sphere/logic/cubit/company_profile_state.dart';
import 'widgets/company_profile_appbar.dart';
import 'widgets/company_profile_body.dart';

/// Halaman Profil Perusahaan (`CompanyProfile`) berbasis `CompanyProfileCubit`.
class CompanyProfile extends StatelessWidget {
  const CompanyProfile({super.key});

  CompanyProfileLogic get _logic => CompanyProfileLogic();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CompanyProfileCubit>(
      create: (_) => CompanyProfileCubit()..initProfile(),
      child: BlocBuilder<CompanyProfileCubit, CompanyProfileState>(
        builder: (context, state) {
          final CompanyProfileCubit cubit = context.read<CompanyProfileCubit>();

          if (state.status == CompanyProfileStatus.error) {
            return Scaffold(
              appBar: AppBar(title: const Text('Profil Perusahaan')),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gagal memuat data perusahaan: ${state.errorMessage ?? '-'}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: cubit.watchCompanyProfile,
                      child: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final bool isLoading =
              state.status == CompanyProfileStatus.initial ||
              state.status == CompanyProfileStatus.loading ||
              state.company == null;

          return Scaffold(
            appBar: CompanyProfileAppBar(
              isAdmin: state.isAdmin,
              onEditPressed: () => cubit.navigateToEdit(context),
            ),
            body: CompanyProfileBody(
              isLoading: isLoading,
              company: state.company,
              logic: _logic,
            ),
          );
        },
      ),
    );
  }
}
