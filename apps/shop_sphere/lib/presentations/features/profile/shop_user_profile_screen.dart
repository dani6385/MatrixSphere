import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/utils/profile_format_utils.dart';
import 'package:matrix_sphere/widgets/profile_header_banner.dart';
import 'package:matrix_sphere/widgets/profile_info_section.dart';
import 'package:matrix_sphere/widgets/profile_unauthenticated_view.dart';
import 'package:shop_sphere/logic/shop_user_profile_controller.dart';
import 'package:shop_sphere/models/shop_user_profile_model.dart';
import 'package:shop_sphere/presentations/features/profile/shop_edit_screen.dart';

class ShopUserProfileScreen extends StatefulWidget {
  final String? targetUid;

  const ShopUserProfileScreen({
    super.key,
    this.targetUid,
  });

  @override
  State<ShopUserProfileScreen> createState() => _ShopUserProfileScreenState();
}

class _ShopUserProfileScreenState extends State<ShopUserProfileScreen> {
  final ShopUserProfileController _controller = ShopUserProfileController();

  String get _activeUid {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (widget.targetUid != null && widget.targetUid!.trim().isNotEmpty) {
      return widget.targetUid!.trim();
    }
    return currentUser?.uid.trim() ?? '';
  }

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onControllerChanged);
    _controller.loadProfile(_activeUid, showLoading: true);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openEditProfileScreen(ShopUserProfileData profile) async {
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => ShopEditScreen(profile: profile),
      ),
    );

    if (updated == true && mounted) {
      await _controller.loadProfile(_activeUid, showLoading: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil diperbarui.')),
      );
    }
  }

  void _handleBack(BuildContext context) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _activeUid;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        body: uid.isEmpty
            ? ProfileUnauthenticatedView(
                onBack: () => _handleBack(context),
                onLogin: () => context.go(AppRoutes.login),
              )
            : RefreshIndicator(
                onRefresh: () => _controller.loadProfile(uid, showLoading: false),
                child: _buildBody(context, uid),
              ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, String uid) {
    final topPadding = MediaQuery.of(context).padding.top;
    final profile = _controller.profile;

    if (_controller.isLoading && profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_controller.errorMessage != null && profile == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _handleBack(context),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const SizedBox(height: 60),
          const Icon(Icons.lock_outline_rounded, size: 46),
          const SizedBox(height: 12),
          Text(
            _controller.errorMessage!,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton.icon(
              onPressed: () => _controller.loadProfile(uid, showLoading: true),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Muat Ulang'),
            ),
          ),
        ],
      );
    }

    if (profile == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(24, topPadding + 24, 24, 32),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => _handleBack(context),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          const SizedBox(height: 60),
          Text(
            'Data profil untuk UID "$uid" tidak ditemukan.',
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final theme = Theme.of(context);
    final roleFlags = ProfileFormatUtils.activeRoleFlags(profile.roles);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        ProfileHeaderBanner(
          bannerUrl: profile.bannerUrl,
          photoUrl: profile.photoUrl,
          topPadding: topPadding,
          onBack: () => _handleBack(context),
          onEditTap: () => _openEditProfileScreen(profile),
        ),
        const SizedBox(height: 54),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      profile.name,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Chip(
                    label: Text(profile.isActive ? 'Aktif' : 'Nonaktif'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Role: ${profile.role}',
                style: theme.textTheme.bodyMedium,
              ),
              if (roleFlags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: roleFlags.map((flag) => Chip(label: Text(flag))).toList(),
                ),
              ],
              const SizedBox(height: 16),
              ProfileInfoSection(
                title: 'Informasi Pribadi',
                rows: [
                  ProfileInfoItem('UID', profile.uid),
                  ProfileInfoItem(
                    'Email',
                    ProfileFormatUtils.displayOrDash(profile.email),
                  ),
                  ProfileInfoItem(
                    'No. Telepon',
                    ProfileFormatUtils.displayOrDash(profile.phone),
                  ),
                  ProfileInfoItem(
                    'Alamat',
                    ProfileFormatUtils.displayOrDash(profile.address),
                  ),
                  ProfileInfoItem(
                    'Verifikasi Matrix',
                    profile.isVerifiedByMatrix ? 'Terverifikasi' : 'Belum',
                  ),
                  ProfileInfoItem(
                    'Status Verifikasi',
                    profile.verificationStatus,
                  ),
                  ProfileInfoItem(
                    'Diverifikasi Oleh',
                    profile.verifiedBy,
                  ),
                  ProfileInfoItem(
                    'Waktu Verifikasi',
                    profile.verifiedAt,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}