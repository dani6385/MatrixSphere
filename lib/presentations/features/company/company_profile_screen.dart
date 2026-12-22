import 'package:flutter/material.dart';

import 'widgets/company_profile_appbar.dart';
import 'widgets/company_profile_body.dart';
import 'widgets/company_profile_data.dart';

class CompanyProfileScreen extends StatelessWidget {
  final CompanyProfileData data;

  CompanyProfileScreen({
    super.key,
    CompanyProfileData? data,
  }) : data = data ?? CompanyProfileData.sample();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CompanyProfileAppBar(
        onSharePressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Membagikan profil ${data.name}')),
          );
        },
        onEditPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fitur edit profil perusahaan belum terhubung')),
          );
        },
      ),
      body: CompanyProfileBody(data: data),
    );
  }
}
