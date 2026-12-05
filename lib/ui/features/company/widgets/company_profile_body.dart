import 'package:flutter/material.dart';
import 'package:matrix_sphere/config/company_config.dart';
import 'package:matrix_sphere/logic/company_profile_logic.dart';
import 'package:matrix_sphere/models/attendance_rule_model.dart';
import 'package:matrix_sphere/models/company_profile_model.dart';
import 'package:matrix_sphere/services/company_service.dart';
import '../../../../widgets/header_profile.dart';
import '../../../../widgets/info_tile.dart';
import '../../../../widgets/matrix_work_hours_summary_card.dart';

class CompanyProfileBody extends StatelessWidget {
  final CompanyProfileLogic logic;

  const CompanyProfileBody({super.key, required this.logic, required bool isLoading, CompanyProfileModel? company});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CompanyProfileBundle>(
      stream: logic.companyStream,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final CompanyProfileBundle bundle =
            snapshot.data ??
            CompanyProfileBundle(
              company: CompanyProfileModel.fromMap(null),
              attendanceRule: AttendanceRuleModel.fromMap(null),
            );

        final CompanyProfileModel company = bundle.company;
        final AttendanceRuleModel rule = bundle.attendanceRule;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 96),
          children: [
            HeaderProfile(company: company, rule: rule, bannerUrl: '',),
            const SizedBox(height: 24),
            const SectionTitle(title: 'Aturan & Operasional'),
            MatrixWorkHoursSummaryCard(rule: rule),
            const SizedBox(height: 22),
            const SectionTitle(title: 'Informasi Perusahaan & Kontak'),
            InfoTile(
              icon: Icons.phone_outlined,
              label: 'Telepon',
              value: company.phone ?? CompanyConfig.unconfiguredText,
            ),
            InfoTile(
              icon: Icons.location_on_outlined,
              label: 'Alamat',
              value: company.address ?? CompanyConfig.unconfiguredText,
            ),
            InfoTile(
              icon: Icons.my_location_outlined,
              label: 'Koordinat & Radius Absensi',
              value:
                  'Titik: ${rule.coordinateText} • Radius: ${rule.radiusText}',
            ),
            InfoTile(
              icon: Icons.camera_alt_outlined,
              label: 'Kebutuhan Lokasi & Kamera',
              value:
                  'Lokasi: ${rule.requireLocation ? 'Wajib' : 'Opsional'} • '
                  'Kamera: ${rule.requirePhoto ? 'Wajib (${rule.photoTypeLabel})' : 'Opsional'} • '
                  'Luar Radius: ${rule.allowOutsideRadius ? 'Diizinkan (Review)' : 'Ditolak'} • '
                  'Toleransi: ${rule.graceMinutes} mnt',
            ),
            InfoTile(
              icon: Icons.info_outline,
              label: 'Deskripsi',
              value: company.description ?? CompanyConfig.emptyDescriptionText,
            ),
          ],
        );
      },
    );
  }
}