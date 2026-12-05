import 'package:flutter/material.dart';
import 'package:matrix_sphere/services/company_service.dart';
import '../form/company_profile_form_controller.dart';
import '../../../../widgets/company_info_form_card.dart';
import '../../../../widgets/company_media_form_card.dart';
import '../../../../widgets/work_hours_form_card.dart';

class EditCompanyBody extends StatelessWidget {
  final Stream<CompanyProfileBundle> companyStream;
  final CompanyProfileFormController form;
  final bool isSaving;
  final bool isLocating;
  final VoidCallback onPickBanner;
  final VoidCallback onPickLogo;
  final VoidCallback onFillCurrentLocation;
  final ValueChanged<String?> onPhotoTypeChanged;

  const EditCompanyBody({
    super.key,
    required this.companyStream,
    required this.form,
    required this.isSaving,
    required this.isLocating,
    required this.onPickBanner,
    required this.onPickLogo,
    required this.onFillCurrentLocation,
    required this.onPhotoTypeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CompanyProfileBundle>(
      stream: companyStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !form.isPopulated) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasData) {
          form.populateFromBundle(
            snapshot.data!.company,
            snapshot.data!.attendanceRule,
          );
        }

        return Form(
          key: form.formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
            children: [
              CompanyMediaFormCard(
                bannerUrl: form.bannerUrlController.text.trim(),
                logoUrl: form.logoUrlController.text.trim(),
                profilePhotoUrl: form.photoUrlController.text.trim(),
                isBusy: isSaving,
                onPickBanner: onPickBanner,
                onPickLogo: onPickLogo,
              ),
              const SizedBox(height: 24),
              CompanyInfoFormCard(form: form),
              const SizedBox(height: 24),
              WorkHoursFormCard(
                form: form,
                isLocating: isLocating,
                isSaving: isSaving,
                onFillCurrentLocation: onFillCurrentLocation,
                onPhotoTypeChanged: onPhotoTypeChanged,
              ),
            ],
          ),
        );
      },
    );
  }
}