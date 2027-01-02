import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_ui/widgets/center_snackbar.dart';

/// Helper penyalinan teks ke clipboard dengan notifikasi tengah otomatis.
class ClipboardHelper {
  ClipboardHelper._();

  /// Menyalin [text] ke clipboard lalu menampilkan [showCenterSnackBar].
  static Future<bool> copy(
    BuildContext context,
    String text, {
    String? successMessage,
    String emptyMessage = 'Tidak ada teks untuk disalin',
    bool showFeedback = true,
  }) async {
    final String value = text.trim();
    if (value.isEmpty) {
      if (showFeedback && context.mounted) {
        showCenterSnackBar(context, emptyMessage, isError: true);
      }
      return false;
    }

    await Clipboard.setData(ClipboardData(text: value));
    if (showFeedback && context.mounted) {
      showCenterSnackBar(
        context,
        successMessage ?? 'Disalin ke clipboard',
        isSuccess: true,
        icon: Icons.copy_rounded,
      );
    }
    return true;
  }
}
