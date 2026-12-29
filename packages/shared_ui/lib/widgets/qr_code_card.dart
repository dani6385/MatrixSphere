import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// Kartu QR code reusable (mis. QR UID user/pekerja atau QR produk).
class QrCodeCard extends StatelessWidget {
  final String data;
  final String title;
  final String? subtitle;
  final String? copyValue;
  final String copyLabel;
  final double qrSize;

  const QrCodeCard({
    super.key,
    required this.data,
    required this.title,
    this.subtitle,
    this.copyValue,
    this.copyLabel = 'Salin UID',
    this.qrSize = 200,
  });

  /// Menampilkan dialog QR code layar ringkas agar mudah dipindai kamera lain.
  static Future<void> showQrDialog(
    BuildContext context, {
    required String data,
    required String title,
    String? subtitle,
    String? copyValue,
    String copyLabel = 'Salin UID',
    double qrSize = 220,
  }) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
        content: SingleChildScrollView(
          child: QrCodeCard(
            data: data,
            title: title,
            subtitle: subtitle,
            copyValue: copyValue,
            copyLabel: copyLabel,
            qrSize: qrSize,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCopy(BuildContext context) async {
    final value = (copyValue ?? data).trim();
    if (value.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: value));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('$copyLabel berhasil disalin.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            subtitle!.trim(),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: QrImageView(
            data: data,
            version: QrVersions.auto,
            size: qrSize,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: Colors.black,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: Colors.black,
            ),
          ),
        ),
        if (copyValue != null && copyValue!.trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          SelectableText(
            copyValue!.trim(),
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              fontFamily: 'monospace',
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _handleCopy(context),
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: Text(copyLabel),
          ),
        ],
      ],
    );
  }
}
