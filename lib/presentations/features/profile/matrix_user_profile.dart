import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/matrix_profile_appbar.dart';
import 'widgets/matrix_profile_body.dart';

class MatrixUserProfile extends StatelessWidget {
  final String usersPath;
  final String? targetUid;

  const MatrixUserProfile({
    super.key,
    this.usersPath = 'users',
    this.targetUid,
  });

  bool _isOwnerUser(Map<String, dynamic>? viewerData) {
    if (viewerData == null) return false;

    final role = (viewerData['role'] ?? viewerData['jabatan'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
    if (role == 'owner' || role == 'pemilik' || role == 'direktur') {
      return true;
    }

    for (final key in ['isOwner', 'is_owner']) {
      final val = viewerData[key];
      if (val == true) return true;
      if (val is String &&
          ['true', '1', 'yes', 'owner'].contains(val.trim().toLowerCase())) {
        return true;
      }
    }

    return false;
  }

  String? _extractBannerUrl(Map<String, dynamic> data) {
    final raw = data['bannerUrl'] ?? data['banerurl'] ?? data['banner_url'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return null;
  }

  String? _extractAvatarUrl(User? fallbackUser, Map<String, dynamic> data) {
    final raw = data['photoUrl'] ?? data['photoURL'] ?? data['avatarUrl'];
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    if (fallbackUser?.photoURL != null &&
        fallbackUser!.photoURL!.trim().isNotEmpty) {
      return fallbackUser.photoURL!.trim();
    }
    return null;
  }

  String _resolveDisplayName(
    String uid,
    Map<String, dynamic> data, {
    User? authUser,
  }) {
    final rtdbName = data['displayName'] ?? data['fullName'] ?? data['name'];
    if (rtdbName is String && rtdbName.trim().isNotEmpty) {
      return rtdbName.trim();
    }
    if (authUser?.displayName != null &&
        authUser!.displayName!.trim().isNotEmpty) {
      return authUser.displayName!.trim();
    }
    final email = data['email'] ?? authUser?.email;
    if (email is String && email.trim().isNotEmpty) {
      return email.trim();
    }
    final shortUid = uid.length >= 8 ? uid.substring(0, 8) : uid;
    return 'Pengguna ($shortUid)';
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
        source: 'MatrixUserProfile._logout',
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

  Future<void> _openEditEmploymentDialog(
    BuildContext context, {
    required String viewedUid,
    required Map<String, dynamic> currentData,
  }) async {
    final roleController = TextEditingController(
      text: (currentData['role'] ?? currentData['jabatan'] ?? '').toString(),
    );
    final statusController = TextEditingController(
      text: (currentData['status'] ?? 'Aktif').toString(),
    );
    final verifiedByController = TextEditingController(
      text: (currentData['verifiedBy'] ?? '').toString(),
    );

    bool isMatrixMember = currentData['isMatrixMember'] == true;
    bool isShopMember = currentData['isShopMember'] == true;
    bool isAdmin = currentData['isAdmin'] == true;
    bool isSaving = false;

    await crashlyticsService.log(
      'MatrixUserProfile: buka dialog edit kepegawaian',
    );
    if (!context.mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Ubah Data Kepegawaian'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: roleController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Jabatan / Role',
                        hintText: 'Contoh: Staf / Karyawan, Supervisor',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: statusController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Status Kepegawaian',
                        hintText: 'Contoh: Aktif, Nonaktif',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: verifiedByController,
                      enabled: !isSaving,
                      decoration: const InputDecoration(
                        labelText: 'Diverifikasi Oleh',
                        hintText: 'Nama / ID Owner',
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('isMatrixMember'),
                      value: isMatrixMember,
                      onChanged: isSaving
                          ? null
                          : (val) => setDialogState(() => isMatrixMember = val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('isShopMember'),
                      value: isShopMember,
                      onChanged: isSaving
                          ? null
                          : (val) => setDialogState(() => isShopMember = val),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('isAdmin'),
                      value: isAdmin,
                      onChanged: isSaving
                          ? null
                          : (val) => setDialogState(() => isAdmin = val),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isSaving ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          setDialogState(() => isSaving = true);
                          try {
                            final roleVal = roleController.text.trim();
                            final statusVal = statusController.text.trim();
                            final verifiedByVal =
                                verifiedByController.text.trim();

                            final updates = <String, Object?>{
                              'role': roleVal,
                              'jabatan': roleVal,
                              'status': statusVal.isEmpty ? 'Aktif' : statusVal,
                              'isMatrixMember': isMatrixMember,
                              'isShopMember': isShopMember,
                              'isAdmin': isAdmin,
                              'verifiedBy':
                                  verifiedByVal.isEmpty ? null : verifiedByVal,
                              'verifiedAt':
                                  DateTime.now().millisecondsSinceEpoch,
                            };

                            await rtdbService.updateData(
                              '$usersPath/$viewedUid',
                              updates,
                            );
                            await crashlyticsService.log(
                              'MatrixUserProfile: owner memperbarui kepegawaian $viewedUid',
                            );

                            if (!dialogContext.mounted) return;
                            Navigator.of(dialogContext).pop();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Data kepegawaian berhasil diperbarui.',
                                ),
                              ),
                            );
                          } catch (e, stack) {
                            await crashlyticsService.recordError(
                              e,
                              stack,
                              reason: 'matrix_update_employment_failed',
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Gagal memperbarui data kepegawaian: $e',
                                ),
                                backgroundColor: Colors.red.shade700,
                              ),
                            );
                          } finally {
                            if (dialogContext.mounted) {
                              setDialogState(() => isSaving = false);
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );

    roleController.dispose();
    statusController.dispose();
    verifiedByController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          final User? authUser = authSnapshot.data;

          if (authUser == null) {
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

          final String viewedUid =
              (targetUid != null && targetUid!.trim().isNotEmpty)
                  ? targetUid!.trim()
                  : authUser.uid;
          final bool isOwnProfile = viewedUid == authUser.uid;

          return StreamBuilder<Map<String, dynamic>?>(
            stream: rtdbService.watchMap('$usersPath/${authUser.uid}'),
            builder: (context, viewerSnapshot) {
              final bool isOwner = _isOwnerUser(viewerSnapshot.data);

              return StreamBuilder<Map<String, dynamic>?>(
                stream: rtdbService.watchMap('$usersPath/$viewedUid'),
                builder: (context, targetSnapshot) {
                  unawaited(crashlyticsService.setUserIdentifier(authUser.uid));
                  unawaited(
                    crashlyticsService.setCustomKey('app_name', 'matrix_sphere'),
                  );

                  if (targetSnapshot.connectionState ==
                          ConnectionState.waiting &&
                      !targetSnapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (targetSnapshot.hasError) {
                    unawaited(
                      crashlyticsService.recordError(
                        targetSnapshot.error!,
                        targetSnapshot.stackTrace,
                        reason: 'matrix_user_profile_watch_user_error',
                      ),
                    );
                  }

                  final Map<String, dynamic> data =
                      targetSnapshot.data ?? const <String, dynamic>{};

                  final VoidCallback? onEditEmployment = isOwner
                      ? () => _openEditEmploymentDialog(
                            context,
                            viewedUid: viewedUid,
                            currentData: data,
                          )
                      : null;

                  final String displayName = _resolveDisplayName(
                    viewedUid,
                    data,
                    authUser: isOwnProfile ? authUser : null,
                  );

                  final String subtitle = isOwnProfile
                      ? (authUser.email ??
                          authUser.phoneNumber ??
                          'ID: ${viewedUid.substring(0, 8)}...')
                      : (data['email']?.toString() ??
                          'ID: ${viewedUid.substring(0, 8)}...');

                  return CustomScrollView(
                    slivers: [
                      MatrixProfileAppbar(
                        displayName: displayName,
                        subtitle: subtitle,
                        avatarUrl: _extractAvatarUrl(
                          isOwnProfile ? authUser : null,
                          data,
                        ),
                        bannerUrl: _extractBannerUrl(data),
                        onEditTap: onEditEmployment,
                      ),
                      MatrixProfileBody(
                        user: isOwnProfile ? authUser : null,
                        profileData: data,
                        isOwner: isOwner,
                        onEditEmployment: onEditEmployment,
                        onLogout:
                            isOwnProfile ? () => _logout(context) : null,
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}