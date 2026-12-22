import 'package:flutter/material.dart';

class VoucherEndDrawer extends StatelessWidget {
  final String voucherCode;
  final String profileName;
  final String durationLabel;
  final String priceLabel;
  final String statusLabel;
  final String? bannerUrl;
  final String? photoUrl;
  final VoidCallback? onCopyCode;
  final VoidCallback? onToggleActive;
  final VoidCallback? onRevoke;

  const VoucherEndDrawer({
    super.key,
    this.voucherCode = 'VCH-8841',
    this.profileName = 'Hotspot 10M',
    this.durationLabel = '24 Jam',
    this.priceLabel = 'Rp 5.000',
    this.statusLabel = 'Unused',
    this.bannerUrl,
    this.photoUrl,
    this.onCopyCode,
    this.onToggleActive,
    this.onRevoke,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Drawer(
      child: Column(
        children: [
          // Header: Banner + Foto Voucher
          SizedBox(
            height: 205,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                bannerUrl != null && bannerUrl!.isNotEmpty
                    ? Image.network(
                        bannerUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => _fallbackBanner(colorScheme),
                      )
                    : _fallbackBanner(colorScheme),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white, width: 2),
                                color: colorScheme.surfaceContainerHighest,
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: photoUrl != null && photoUrl!.isNotEmpty
                                  ? Image.network(
                                      photoUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.qr_code_2,
                                        size: 32,
                                      ),
                                    )
                                  : const Icon(Icons.qr_code_2, size: 32),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    voucherCode,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      fontFamily: 'monospace',
                                    ),
                                  ),
                                  Text(
                                    profileName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white.withValues(alpha: 0.86),
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.withValues(alpha: 0.30),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.amberAccent,
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Text(
                                      statusLabel,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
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
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Masa Aktif'),
                  subtitle: Text(durationLabel),
                ),
                ListTile(
                  leading: const Icon(Icons.payments_outlined),
                  title: const Text('Tarif Voucher'),
                  subtitle: Text(priceLabel),
                ),
                ListTile(
                  leading: const Icon(Icons.copy_outlined),
                  title: const Text('Salin Kode Voucher'),
                  onTap: onCopyCode,
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.pause_circle_outline),
                  title: const Text('Enable / Disable Voucher'),
                  onTap: onToggleActive,
                ),
              ],
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: onRevoke,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus / Revoke Voucher'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackBanner(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [scheme.primaryContainer, scheme.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
