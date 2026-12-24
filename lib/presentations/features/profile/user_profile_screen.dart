import 'package:flutter/material.dart';

import 'widgets/profile_appbar.dart';
import 'widgets/profile_body.dart';
import 'widgets/profile_data.dart';

class UserProfileScreen extends StatelessWidget {
  final UserProfileData data;

  const UserProfileScreen({
    super.key,
    UserProfileData? data,
  }) : data = data ?? const UserProfileData(
          name: 'Rina Kusuma',
          role: 'Network & System Administrator',
          email: 'rina.kusuma@perusahaan.co.id',
          phone: '+62 812-3456-7890',
          department: 'Infrastructure & Operations',
          location: 'Cianjur, Jawa Barat',
          bannerUrl:
              'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?w=1200',
          avatarUrl:
              'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400',
        );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: ProfileAppBar(
        onEditPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fitur edit profil belum terhubung')),
          );
        }, isEditing: true, onToggleEdit: () {  },
      ),
      body: ProfileBody(
        data: data,
        onLogoutPressed: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Aksi keluar ditekan')),
          );
        },
      ),
    );
  }
}
