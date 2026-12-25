// packages/shared_services/lib/widgets/pulsing_login_button.dart (atau di folder shared UI)
import 'package:flutter/material.dart';

class PulsingLoginButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color baseColor;
  final Color glowColor;
  final Widget? leading;

  const PulsingLoginButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.baseColor = const Color(0xFF1E1E2C),
    this.glowColor = const Color(0xFF00E5FF),
    this.leading,
  });

  @override
  State<PulsingLoginButton> createState() => _PulsingLoginButtonState();
}

class _PulsingLoginButtonState extends State<PulsingLoginButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulse = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool enabled = !widget.isLoading && widget.onPressed != null;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final double t = enabled ? _pulse.value : 0.0;
        final double glowBlur = 6.0 + (14.0 * t);
        final double glowSpread = 0.5 + (2.5 * t);
        final double glowAlpha = 0.20 + (0.45 * t);

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: widget.glowColor.withValues(alpha: glowAlpha),
                      blurRadius: glowBlur,
                      spreadRadius: glowSpread,
                    ),
                  ]
                : const [],
          ),
          child: child,
        );
      },
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: ElevatedButton(
          onPressed: enabled ? widget.onPressed : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: widget.baseColor,
            disabledBackgroundColor: Colors.grey.shade400,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: widget.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (widget.leading != null) ...[
                      widget.leading!,
                      const SizedBox(width: 10),
                    ],
                    Text(
                      widget.label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}