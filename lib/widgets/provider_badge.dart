import 'package:flutter/material.dart';

class ProviderBadge extends StatelessWidget {
  final String text;
  final Color backgroundColor;
  final Color textColor;

  const ProviderBadge({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontWeight: FontWeight.w900,
          fontSize: text.length > 1 ? 10.5 : 15,
        ),
      ),
    );
  }
}