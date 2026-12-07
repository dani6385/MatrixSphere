// lib/features/profile/widgets/user_profile_body.dart
import 'package:flutter/material.dart';
import 'package:matrix_sphere/models/user_profile_model.dart';
import 'package:shared_ui/shared_ui.dart';


class UserProfileBody extends StatelessWidget {
  final bool isLoading;
  final UserProfileModel? profile;

  const UserProfileBody({
    super.key,
    required this.isLoading,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && profile == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final UserProfileModel? data = profile;
    if (data == null) {
      return const Center(child: Text('Data profil tidak tersedia.'));
    }

    final ThemeData theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async {},
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (isLoading) const LinearProgressIndicator(minHeight: 2),
          _HeaderSection(profile: data),
          const SizedBox(height: 56),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  data.displayName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '${data.role} • ${data.department}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.stars_rounded,
                        label: 'Poin',
                        value: data.points.toString(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MetricCard(
                        icon: Icons.verified_rounded,
                        label: 'Tepat Waktu',
                        value: '${data.onTimeCount}x',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _InfoTile(
                  icon: Icons.badge_outlined,
                  label: 'ID Pekerja',
                  value: data.employeeId,
                ),
                _InfoTile(
                  icon: Icons.work_outline,
                  label: 'Status Kepegawaian',
                  value: data.employmentStatus,
                ),
                _InfoTile(
                  icon: Icons.calendar_today_outlined,
                  label: 'Tanggal Mulai & Masa Kerja',
                  value: data.startDateDisplay,
                ),
                _InfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: data.email,
                ),
                _InfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Telepon',
                  value: data.phone,
                ),
                _InfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Alamat',
                  value: data.address,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  final UserProfileModel profile;

  const _HeaderSection({required this.profile});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          height: 140,
          width: double.infinity,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            image: profile.bannerUrl.isNotEmpty
                ? DecorationImage(
                    image: NetworkImage(profile.bannerUrl),
                    fit: BoxFit.cover,
                  )
                : null,
          ),
        ),
        Positioned(
          bottom: -48,
          child: CircleAvatar(
            radius: 50,
            backgroundColor: colorScheme.surface,
            child: CircleAvatar(
              radius: 46,
              backgroundColor: colorScheme.secondaryContainer,
              backgroundImage:
                  profile.photoUrl.isNotEmpty ? NetworkImage(profile.photoUrl) : null,
              child: profile.photoUrl.isEmpty
                  ? const Icon(Icons.person, size: 42)
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        child: Column(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: 6),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}