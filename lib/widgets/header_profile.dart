import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/attendance_rule_model.dart';
import 'package:matrix_sphere/models/company_profile_model.dart';
import 'package:shared_ui/shared_ui.dart';

class HeaderProfile extends StatelessWidget {
  final CompanyProfileModel company;
  final AttendanceRuleModel? rule;
  final String? userPhotoUrl;
  final String bannerUrl;
  final double bannerHeight;
  final double avatarRadius;
  final IconData fallbackIcon;

  static const double _bannerHeight = 184;
  static const double _avatarRadius = 42;
  static const double _avatarOverlap = 36;

  const HeaderProfile({
    super.key,
    required this.company,
    this.rule,
    this.userPhotoUrl,
    required this.bannerUrl,
    this.bannerHeight = 140,
    this.avatarRadius = 46,
    this.fallbackIcon = Icons.person,
  });
  Widget _buildAvatarCircle({
    required BuildContext context,
    required ColorScheme colorScheme,
    required double radius,
    required String? imageUrl,
    required IconData fallbackIcon,
    required Color iconColor,
    required Color bgColor,
  }) {
    final String trimmedUrl = imageUrl?.trim() ?? '';
    final bool hasImage = trimmedUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border.all(color: colorScheme.outlineVariant, width: 1.5),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: bgColor,
        backgroundImage: hasImage ? NetworkImage(trimmedUrl) : null,
        child: !hasImage
            ? Icon(fallbackIcon, size: radius * 0.8, color: iconColor)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    final String statusLabel = (rule?.isAttendanceEnabled ?? true)
        ? 'Absensi Aktif • ${rule?.workStart ?? '08:00'} - ${rule?.workEnd ?? '17:00'}'
        : 'Absensi Nonaktif';

    return Column(
      children: [
        SizedBox(
          height: _bannerHeight + _avatarOverlap,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                height: bannerHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  image: bannerUrl.isNotEmpty
                      ? DecorationImage(
                          image: NetworkImage(bannerUrl),
                          fit: BoxFit.cover,
                        )
                      : null,
                ),
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  height: _bannerHeight,
                  width: double.infinity,
                  child: company.hasBanner
                      ? Image.network(
                          company.bannerUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            color: colorScheme.surfaceContainerHighest,
                            child: Center(
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 38,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                          color: colorScheme.surfaceContainerHighest,
                          child: Center(
                            child: Icon(
                              Icons.panorama_outlined,
                              size: 42,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildAvatarCircle(
                        context: context,
                        colorScheme: colorScheme,
                        radius: _avatarRadius,
                        imageUrl: company.hasLogo ? company.logoUrl : null,
                        fallbackIcon: Icons.apartment,
                        iconColor: colorScheme.primary,
                        bgColor: colorScheme.primaryContainer,
                      ),
                      const SizedBox(width: 14),
                      _buildAvatarCircle(
                        context: context,
                        colorScheme: colorScheme,
                        radius: _avatarRadius,
                        imageUrl: userPhotoUrl,
                        fallbackIcon: Icons.person_outline,
                        iconColor: colorScheme.secondary,
                        bgColor: colorScheme.secondaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          company.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          company.email,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Text(
            statusLabel,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
