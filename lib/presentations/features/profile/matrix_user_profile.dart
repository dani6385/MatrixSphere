import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'matrix_edit_profile.dart';
import 'widgets/matrix_profile_appbar.dart';
import 'widgets/matrix_profile_body.dart';

class MatrixUserProfile extends StatelessWidget {
  final String usersPath;

  const MatrixUserProfile({super.key, this.usersPath = 'users'});

  String? _extractBannerUrl(Map<String, dynamic> data) {
    final raw = data['bannerUrl'] ?? data['banerurl'] ?? data['banner_url'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  String? _extractAvatarUrl(User? user, Map<String, dynamic> data) {
    final raw = data['photoUrl'] ?? data['photoURL'] ?? data['avatarUrl'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    if (user?.photoURL != null && user!.photoURL!.trim().isNotEmpty) {
      return user.photoURL!.trim();
    }
    return null;
  }

  String _resolveDisplayName(User user, Map<String, dynamic> data) {
    final rtdbName = data['displayName'];
    if (rtdbName is String && rtdbName.trim().isNotEmpty) {
      return rtdbName.trim();
    }
    if (user.displayName != null && user.displayName!.trim().isNotEmpty) {
      return user.displayName!.trim();
    }
    if (user.email != null && user.email!.trim().isNotEmpty) {
      return user.email!.trim();
    }
    if (user.phoneNumber != null && user.phoneNumber!.trim().isNotEmpty) {
      return user.phoneNumber!.trim();
    }
    return 'Pengguna';
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await crashlyticsService.log('MatrixUserProfile: mulai logout');
      await FirebaseAuth.instance.signOut();
      await crashlyticsService.setUserIdentifier('');
      if (!context.mounted) return;
      AppNavigation.goToHome(context);
    } catch (e, stack) {
      await crashlyticsService.recordError(
        e,
        stack,
        reason: 'matrix_user_profile_logout_failed',
      );
      await rtdbService.logAppError(
        source: 'matrixUserProfile._logout',
        error: e,
        stackTrace: stack,
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal keluar: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openEditPage(
    BuildContext context,
    User user,
    Map<String, dynamic> data,
  ) {
    unawaited(crashlyticsService.log('matrixUserProfile: buka MatrixEditProfile'));
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MatrixEditProfile(
          user: user,
          initialData: data,
          rtdbRootPath: usersPath,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final User? user = authSnapshot.data;

          if (user == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_off_outlined, size: 56),
                    const SizedBox(height: 12),
                    const Text(
                      'Anda belum masuk ke akun.',
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => AppNavigation.pushToLogin(context),
                      icon: const Icon(Icons.login),
                      label: const Text('Masuk ke Akun'),
                    ),
                  ],
                ),
              ),
            );
          }

          return StreamBuilder<Map<String, dynamic>?>(
            stream: rtdbService.watchMap('$usersPath/${user.uid}'),
            builder: (context, dbSnapshot) {
              unawaited(crashlyticsService.setUserIdentifier(user.uid));
              unawaited(
                crashlyticsService.setCustomKey('app_name', 'matrix_sphere'),
              );
              if (dbSnapshot.connectionState == ConnectionState.waiting &&
                  !dbSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              if (dbSnapshot.hasError) {
                unawaited(
                  crashlyticsService.recordError(
                    dbSnapshot.error!,
                    dbSnapshot.stackTrace,
                    reason: 'matrix_user_profile_watch_user_error',
                  ),
                );
              }
              final Map<String, dynamic> data =
                  dbSnapshot.data ?? const <String, dynamic>{};
              final String displayName = _resolveDisplayName(user, data);
              final String subtitle =
                  user.email ??
                  user.phoneNumber ??
                  'ID: ${user.uid.substring(0, 8)}...';

              return CustomScrollView(
                slivers: [
                  MatrixProfileAppbar(
                    displayName: displayName,
                    subtitle: subtitle,
                    avatarUrl: _extractAvatarUrl(user, data),
                    bannerUrl: _extractBannerUrl(data),
                    onEditTap: () => _openEditPage(context, user, data),
                  ),
                  MatrixProfileBody(
                    user: user,
                    profileData: data,
                    //onEditProfile: () => _openEditPage(context, user, data),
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
