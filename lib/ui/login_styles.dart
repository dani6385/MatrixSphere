import 'package:flutter/material.dart';

class LoginStyles {
  static const Color googlePrimaryColor = Color(0xFF1565C0);
  static const Color googleGlowColor = Color(0xFF42A5F5);

  static InputDecoration inputDecoration({
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(prefixIcon),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
      ),
    );
  }
}