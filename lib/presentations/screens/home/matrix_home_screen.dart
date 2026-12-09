//lib/presentations/screens/home/matrix_home_screen.dart
import 'package:flutter/material.dart';

class MatrixHomeScreen extends StatelessWidget {
  final String? userId;

  const MatrixHomeScreen({
    super.key,
    this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Beranda'),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      body: const SafeArea(
        child: Center(
          child: Text(
            'Halaman Beranda',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF6E6E6E),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}