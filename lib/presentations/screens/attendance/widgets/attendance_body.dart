import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class AttendanceBody extends StatelessWidget {
  final bool isCameraInitialized;
  final CameraController? cameraController;
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final bool isProcessing;
  final VoidCallback? onSubmit;
  final Future<Map<String, dynamic>?> Function(String code)? onLookupEmployee;
  final Future<void> Function(Map<String, dynamic>? record)?
      onAttendanceSubmitted;

  const AttendanceBody({
    super.key,
    required this.isCameraInitialized,
    required this.cameraController,
    required this.isLoadingLocation,
    required this.isInRange,
    required this.distanceToOffice,
    required this.isProcessing,
    required this.onSubmit,
    this.onLookupEmployee,
    this.onAttendanceSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    if (!isCameraInitialized || cameraController == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return Stack(
      children: [
        Positioned.fill(child: CameraPreview(cameraController!)),
      ],
    );
  }
}