import 'package:flutter/material.dart';

/// Kumpulan helper dialog modern yang aman terhadap lifecycle `BuildContext`.
class DialogHelper {
  DialogHelper._();

  static OverlayEntry? _loadingOverlay;

  /// Menampilkan dialog konfirmasi dan mengembalikan `true` jika disetujui.
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Ya',
    String cancelLabel = 'Batal',
    bool isDestructive = false,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(cancelLabel),
            ),
            FilledButton(
              style: isDestructive
                  ? FilledButton.styleFrom(
                      backgroundColor: colorScheme.error,
                      foregroundColor: colorScheme.onError,
                    )
                  : null,
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  /// Menampilkan dialog informasi satu tombol.
  static Future<void> alert(
    BuildContext context, {
    required String title,
    required String message,
    String buttonLabel = 'Mengerti',
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  /// Menampilkan dialog kesalahan dengan gaya error tema aktif.
  static Future<void> error(
    BuildContext context, {
    String title = 'Terjadi Kesalahan',
    required String message,
    String buttonLabel = 'Tutup',
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: colorScheme.error),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
          content: Text(message),
          actions: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colorScheme.error),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(buttonLabel),
            ),
          ],
        );
      },
    );
  }

  /// Menampilkan overlay loading di atas seluruh UI tanpa mengganggu stack navigator.
  static void showLoading(BuildContext context, {String? message}) {
    hideLoading();
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    final entry = OverlayEntry(
      builder: (overlayContext) {
        final theme = Theme.of(overlayContext);
        return PopScope(
          canPop: false,
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.45),
            child: Center(
              child: Card(
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 20,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      if (message != null && message.trim().isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          message.trim(),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    _loadingOverlay = entry;
    overlay.insert(entry);
  }

  /// Menutup overlay loading yang dibuka oleh [showLoading].
  static void hideLoading() {
    final entry = _loadingOverlay;
    _loadingOverlay = null;
    if (entry != null && entry.mounted) {
      entry.remove();
    }
  }
}
