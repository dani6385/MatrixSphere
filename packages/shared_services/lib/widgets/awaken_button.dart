import 'package:flutter/material.dart';

class AwakenButton extends StatefulWidget {
  final String label;
  final Widget? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color primaryColor;
  final Color glowColor;
  final double height;
  final double borderRadius;

  const AwakenButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.isLoading = false,
    this.primaryColor = const Color(0xFF1565C0),
    this.glowColor = const Color(0xFF42A5F5),
    this.height = 54,
    this.borderRadius = 16,
  });

  @override
  State<AwakenButton> createState() => _AwakenButtonState();
}

class _AwakenButtonState extends State<AwakenButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _glowAnimation;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _glowAnimation = CurvedAnimation(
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
    final bool isEnabled = widget.onPressed != null && !widget.isLoading;

    return AnimatedBuilder(
      animation: _glowAnimation,
      builder: (context, child) {
        final double glowValue = isEnabled ? _glowAnimation.value : 0.0;

        return AnimatedScale(
          scale: _isPressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 120),
          child: Container(
            height: widget.height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.borderRadius),
              gradient: LinearGradient(
                colors: isEnabled
                    ? [
                        widget.primaryColor,
                        Color.lerp(
                          widget.primaryColor,
                          widget.glowColor,
                          0.35 + (0.25 * glowValue),
                        )!,
                      ]
                    : [Colors.grey.shade400, Colors.grey.shade500],
              ),
              boxShadow: isEnabled
                  ? [
                      BoxShadow(
                        color: widget.glowColor.withValues(
                          alpha: 0.25 + (0.35 * glowValue),
                        ),
                        blurRadius: 10 + (12 * glowValue),
                        spreadRadius: 1 + (2.5 * glowValue),
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                onTap: isEnabled ? widget.onPressed : null,
                onHighlightChanged: (pressed) {
                  if (mounted) setState(() => _isPressed = pressed);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Center(
                    child: widget.isLoading
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (widget.icon != null) ...[
                                widget.icon!,
                                const SizedBox(width: 12),
                              ],
                              Flexible(
                                child: Text(
                                  widget.label,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.3,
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
      },
    );
  }
}