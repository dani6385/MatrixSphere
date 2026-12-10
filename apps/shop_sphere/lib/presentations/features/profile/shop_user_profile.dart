import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

import 'widgets/profile_appbar.dart';
import 'widgets/profile_body.dart';
import 'shop_edit_profile.dart';

class ShopUserProfile extends StatelessWidget {
  final String rtdbRootPath;

  const ShopUserProfile({
    super.key,
    this.rtdbRootPath = 'users',
  });

  Map<String, dynamic> _parseRtdbMap(Object? rawValue) {
    if (rawValue is Map) {
      return rawValue.map((key, value) => MapEntry(key.toString(), value));
    }
    return <String, dynamic>{};
  }

  String? _extractBannerUrl(Map<String, dynamic> data) {
    final raw = data['bannerUrl'] ?? data['banerurl'] ?? data['banner_url'];
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    return null;
  }

  String? _extractAvatarUrl(User? user, Map<String, dynamic> data) {
    final raw = data['photoUrl'] ?? data['photoURL'] ?? data['avatarUrl'];
    if (raw is String && raw.trim().isNotEmpty) return raw.trim();
    if (user?.photoURL != null && user!.photoURL!.trim().isNotEmpty) {
      return user.photoURL!.trim();
    }
    return null;
  }

  Future<void> _logout(BuildContext context) async {
    await FirebaseAuth.instance.signOut();
    if (context.mounted) {
      AppNavigation.goToHome(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final user = authSnapshot.data;
          if (user == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Anda belum login.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => AppNavigation.pushToLogin(context),
                    child: const Text('Masuk ke Akun'),
                  ),
                ],
              ),
            );
          }

          final ref = FirebaseDatabase.instance.ref('$rtdbRootPath/${user.uid}');
          return StreamBuilder<DatabaseEvent>(
            stream: ref.onValue,
            builder: (context, dbSnapshot) {
              final data = _parseRtdbMap(dbSnapshot.data?.snapshot.value);
              final displayName =
                  ((data['displayName'] as String?)?.trim().isNotEmpty == true
                          ? (data['displayName'] as String).trim()
                          : (user.displayName?.trim().isNotEmpty == true
                              ? user.displayName!
                              : (user.email ?? 'Pengguna')));
              final subtitle = user.email ??
                  user.phoneNumber ??
                  'ID: ${user.uid.substring(0, 8)}...';

              return CustomScrollView(
                slivers: [
                  ProfileAppbar(
                    displayName: displayName,
                    subtitle: subtitle,
                    avatarUrl: _extractAvatarUrl(user, data),
                    bannerUrl: _extractBannerUrl(data),
                    onEditTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ShopEditProfile(
                            user: user,
                            initialData: data,
                            rtdbRootPath: rtdbRootPath,
                          ),
                        ),
                      );
                    },
                  ),
                  ProfileBody(
                    user: user,
                    profileData: data,
                    onEditProfile: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ShopEditProfile(
                            user: user,
                            initialData: data,
                            rtdbRootPath: rtdbRootPath,
                          ),
                        ),
                      );
                    },
                    onLogout: () => _logout(context),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}