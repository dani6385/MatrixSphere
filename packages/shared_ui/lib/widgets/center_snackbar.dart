import 'dart:async';

import 'package:flutter/material.dart';

OverlayEntry? _activeCenterSnackBarEntry;
Timer? _activeCenterSnackBarTimer;
VoidCallback? _activeCenterSnackBarDismiss;

/// Menutup center snackbar yang sedang tampil (jika ada).
void hideCenterSnackBar() {
  _activeCenterSnackBarTimer?.cancel();
  _activeCenterSnackBarTimer = null;
  _activeCenterSnackBarDismiss = null;
  final entry = _activeCenterSnackBarEntry;
  _activeCenterSnackBarEntry = null;
  if (entry != null && entry.mounted) {
    entry.remove();
  }
}

/// Menampilkan notifikasi (snackbar) berbasis `OverlayEntry` tepat di tengah
/// layar dengan animasi fade dan scale yang halus.
///
/// Tidak terpengaruh `extendBody: true`, `BottomNavBar`, drawer, maupun
/// keyboard sehingga aman dipakai di seluruh aplikasi ekosistem Matrix Sphere.
void showCenterSnackBar(
  BuildContext context,
  String message, {
  bool isError = false,
  bool isSuccess = false,
  IconData? icon,
  Color? backgroundColor,
  Color foregroundColor = Colors.white,
  Duration duration = const Duration(seconds: 2),
  EdgeInsetsGeometry margin = const EdgeInsets.symmetric(horizontal: 28),
  double maxWidth = 380,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  final text = message.trim();
  if (text.isEmpty) return;

  // Tutup snackbar tengah sebelumnya agar tidak menumpuk.
  hideCenterSnackBar();

  final Color resolvedBg =
      backgroundColor ??
      (isError
          ? Colors.red.shade700
          : isSuccess
          ? Colors.green.shade700
          : const Color(0xE6212121));

  final IconData? resolvedIcon =
      icon ??
      (isError
          ? Icons.error_outline_rounded
          : isSuccess
          ? Icons.check_circle_outline_rounded
          : null);

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _CenterSnackBarOverlay(
      message: text,
      backgroundColor: resolvedBg,
      foregroundColor: foregroundColor,
      icon: resolvedIcon,
      margin: margin,
      maxWidth: maxWidth,
      duration: duration,
      onRegisterDismiss: (dismiss) {
        if (identical(_activeCenterSnackBarEntry, entry)) {
          _activeCenterSnackBarDismiss = dismiss;
        }
      },
      onFinished: () {
        if (identical(_activeCenterSnackBarEntry, entry)) {
          _activeCenterSnackBarEntry = null;
          _activeCenterSnackBarTimer?.cancel();
          _activeCenterSnackBarTimer = null;
          _activeCenterSnackBarDismiss = null;
        }
        if (entry.mounted) {
          entry.remove();
        }
      },
    ),
  );

  _activeCenterSnackBarEntry = entry;
  overlay.insert(entry);

  _activeCenterSnackBarTimer = Timer(duration, () {
    final dismiss = _activeCenterSnackBarDismiss;
    if (dismiss != null && identical(_activeCenterSnackBarEntry, entry)) {
      dismiss();
    } else if (identical(_activeCenterSnackBarEntry, entry)) {
      hideCenterSnackBar();
    }
  });
}

class _CenterSnackBarOverlay extends StatefulWidget {
  const _CenterSnackBarOverlay({
    required this.message,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.margin,
    required this.maxWidth,
    required this.duration,
    required this.onRegisterDismiss,
    required this.onFinished,
    this.icon,
  });

  final String message;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;
  final EdgeInsetsGeometry margin;
  final double maxWidth;
  final Duration duration;
  final ValueChanged<VoidCallback> onRegisterDismiss;
  final VoidCallback onFinished;

  @override
  State<_CenterSnackBarOverlay> createState() => _CenterSnackBarOverlayState();
}

class _CenterSnackBarOverlayState extends State<_CenterSnackBarOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  bool _dismissing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      reverseDuration: const Duration(milliseconds: 180),
    );
    _opacity = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeIn,
      ),
    );
    widget.onRegisterDismiss(_dismiss);
    unawaited(_controller.forward());
  }

  void _dismiss() {
    if (_dismissing || !mounted) return;
    _dismissing = true;
    unawaited(
      _controller.reverse().whenComplete(() {
        widget.onFinished();
      }),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: FadeTransition(
          opacity: _opacity,
          child: ScaleTransition(
            scale: _scale,
            child: Material(
              color: Colors.transparent,
              child: Container(
                margin: widget.margin,
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: widget.backgroundColor,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(
                        widget.icon,
                        color: widget.foregroundColor,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        widget.message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: widget.foregroundColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
