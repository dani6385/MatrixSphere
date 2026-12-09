//lib/presentations/screens/home/matrix_home_screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';

class MatrixHomeScreen extends StatelessWidget {
  final String? userId;
  final void Function(BuildContext context, String uid)? onOpenUserProfile;

  const MatrixHomeScreen({super.key, this.userId, this.onOpenUserProfile});

  String _resolveUid() {
    final explicit = userId?.trim() ?? '';
    if (explicit.isNotEmpty) return explicit;
    return FirebaseAuth.instance.currentUser?.uid.trim() ?? '';
  }

  void _handleOpenProfile(BuildContext context, String uid) {
    Navigator.of(context).pop(); // tutup endDrawer terlebih dahulu
    if (onOpenUserProfile != null) {
      onOpenUserProfile!(context, uid);
      return;
    }

    // Ganti dengan rute atau helper navigasi profil Matrix Sphere Anda bila sudah terpasang:
    // AppNavigation.pushToUserProfile(context, targetUid: uid);
    AppNavigation.pushToUserProfile(context, targetUid: uid);
  }

  @override
  Widget build(BuildContext context) {
    final activeUid = _resolveUid();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Beranda'),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        actions: [
          Builder(
            builder: (scaffoldContext) => IconButton(
              tooltip: 'Menu Profil',
              onPressed: () => Scaffold.of(scaffoldContext).openEndDrawer(),
              icon: const Icon(Icons.menu_rounded),
            ),
          ),
        ],
      ),
      endDrawer: _MatrixProfileEndDrawer(
        uid: activeUid,
        onTapProfile: (uid) => _handleOpenProfile(context, uid),
      ),
      body: const SafeArea(
        child: Center(
          child: Text(
            'Halaman Beranda',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF6E6E6E),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _MatrixProfileEndDrawer extends StatelessWidget {
  final String uid;
  final void Function(String uid) onTapProfile;

  const _MatrixProfileEndDrawer({
    required this.uid,
    required this.onTapProfile,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authUser = FirebaseAuth.instance.currentUser;
    final effectiveUid = uid.isNotEmpty ? uid : (authUser?.uid ?? '');

    if (effectiveUid.isEmpty) {
      return Drawer(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.person_off_outlined, size: 44),
                const SizedBox(height: 12),
                const Text(
                  'UID pengguna tidak ditemukan.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Drawer(
      child: StreamBuilder<DatabaseEvent>(
        stream: FirebaseDatabase.instance.ref('users/$effectiveUid').onValue,
        builder: (context, snapshot) {
          Map<dynamic, dynamic> userMap = const {};
          if (snapshot.hasData && snapshot.data?.snapshot.value is Map) {
            userMap = Map<dynamic, dynamic>.from(
              snapshot.data!.snapshot.value as Map,
            );
          }

          String readField(List<dynamic> candidates, String fallback) {
            for (final item in candidates) {
              final value = item?.toString().trim() ?? '';
              if (value.isNotEmpty) return value;
            }
            return fallback;
          }

          final name = readField([
            userMap['name'],
            authUser?.displayName,
          ], 'Pengguna');
          final email = readField([
            userMap['email'],
            authUser?.email,
          ], 'UID: $effectiveUid');
          final role = readField([userMap['role']], 'Anggota');
          final photoUrl = readField([
            userMap['photoUrl'],
            authUser?.photoURL,
          ], '');
          final bannerUrl = readField([userMap['bannerUrl']], '');

          return SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  onTap: () => onTapProfile(effectiveUid),
                  child: SizedBox(
                    height: 205,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (bannerUrl.isNotEmpty)
                          Image.network(
                            bannerUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              color: theme.colorScheme.primaryContainer,
                            ),
                          )
                        else
                          Container(color: theme.colorScheme.primaryContainer),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.20),
                                Colors.black.withValues(alpha: 0.78),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: theme.colorScheme.surface,
                                child: CircleAvatar(
                                  radius: 28,
                                  backgroundColor: theme.colorScheme.primary,
                                  backgroundImage: photoUrl.isNotEmpty
                                      ? NetworkImage(photoUrl)
                                      : null,
                                  child: photoUrl.isEmpty
                                      ? const Icon(
                                          Icons.person_rounded,
                                          color: Colors.white,
                                          size: 28,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.chevron_right_rounded,
                                    color: Colors.white70,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.person_outline_rounded),
                  title: const Text('Lihat Profil Pengguna'),
                  subtitle: Text('Role: $role'),
                  onTap: () => onTapProfile(effectiveUid),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
