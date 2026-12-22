import 'package:flutter/material.dart';
import 'live_streaming_data.dart';

class LiveStreamingEndDrawer extends StatelessWidget {
  final SellerDrawerProfile seller;
  final String streamKeyMasked;
  final VoidCallback? onCopyStreamKey;
  final VoidCallback? onOpenProfile;
  final VoidCallback? onOpenCompanyProfile;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const LiveStreamingEndDrawer({
    super.key,
    required this.seller,
    this.streamKeyMasked = 'live_seller_••••_9042',
    this.onCopyStreamKey,
    this.onOpenProfile,
    this.onOpenCompanyProfile,
    this.onOpenSettings,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Banner + Foto Profil Seller
          SizedBox(
            height: 222,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.network(
                  seller.bannerUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [scheme.secondary, scheme.primary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Stack(
                              children: [
                                CircleAvatar(
                                  radius: 33,
                                  backgroundColor: scheme.surface,
                                  child: CircleAvatar(
                                    radius: 31,
                                    backgroundImage:
                                        NetworkImage(seller.avatarUrl),
                                    onBackgroundImageError: (_, _) {},
                                    child: seller.avatarUrl.isEmpty
                                        ? const Icon(Icons.person, size: 30)
                                        : null,
                                  ),
                                ),
                                Positioned(
                                  right: 1,
                                  bottom: 1,
                                  child: Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      color: seller.isLive
                                          ? const Color(0xFFEF4444)
                                          : Colors.green,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    seller.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    seller.shopName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.9),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                  Text(
                                    seller.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.72),
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            _SellerStatPill(
                              label: 'Pengikut',
                              value: '${seller.totalFollowers}',
                            ),
                            const SizedBox(width: 8),
                            _SellerStatPill(
                              label: 'Terjual Live',
                              value: '${seller.totalSalesCount}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                ListTile(
                  leading: const Icon(Icons.key_outlined),
                  title: const Text('Stream Key'),
                  subtitle: Text(streamKeyMasked),
                  trailing: onCopyStreamKey == null
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.copy_outlined),
                          tooltip: 'Salin Stream Key',
                          onPressed: () {
                            Navigator.pop(context);
                            onCopyStreamKey!();
                          },
                        ),
                ),
                const Divider(),
                if (onOpenProfile != null)
                  ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('Profil Seller'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenProfile!();
                    },
                  ),
                if (onOpenCompanyProfile != null)
                  ListTile(
                    leading: const Icon(Icons.apartment_outlined),
                    title: const Text('Profil Perusahaan'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenCompanyProfile!();
                    },
                  ),
                if (onOpenSettings != null)
                  ListTile(
                    leading: const Icon(Icons.tune_outlined),
                    title: const Text('Pengaturan Encoder'),
                    onTap: () {
                      Navigator.pop(context);
                      onOpenSettings!();
                    },
                  ),
              ],
            ),
          ),

          if (onLogout != null) ...[
            const Divider(height: 1),
            ListTile(
              leading: Icon(Icons.logout, color: scheme.error),
              title: Text(
                'Keluar dari Sesi',
                style: TextStyle(color: scheme.error),
              ),
              onTap: () {
                Navigator.pop(context);
                onLogout!();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SellerStatPill extends StatelessWidget {
  final String label;
  final String value;

  const _SellerStatPill({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Text(
        '$label: $value',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
