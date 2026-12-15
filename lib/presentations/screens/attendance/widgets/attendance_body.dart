import 'dart:core';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

class AttendanceBody extends StatelessWidget {
  final bool isCameraInitialized;
  final CameraController? cameraController;
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final bool isProcessing;
  final Future<void> Function()? onSubmit;
  final Future<Map<String, dynamic>?> Function(String code)? onLookupEmployee;
  final Future<void> Function(Map<dynamic, dynamic>? record)?
  onAttendanceSubmitted;

  const AttendanceBody({
    super.key,
    required this.isCameraInitialized,
    required this.cameraController,
    required this.isLoadingLocation,
    required this.isInRange,
    required this.distanceToOffice,
    required this.isProcessing,
    this.onSubmit,
    this.onLookupEmployee,
    this.onAttendanceSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final systemBottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = 96.0 + systemBottomInset;

    return RefreshIndicator(
      onRefresh: () async {},
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Card(
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: SizedBox(
                        height: 360,
                        child:
                            (!isCameraInitialized || cameraController == null)
                            ? const Center(child: CircularProgressIndicator())
                            : CameraPreview(cameraController!),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              isLoadingLocation
                                  ? Icons.my_location
                                  : (isInRange
                                        ? Icons.check_circle
                                        : Icons.location_off),
                              color: isLoadingLocation
                                  ? theme.colorScheme.primary
                                  : (isInRange ? Colors.green : Colors.red),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isLoadingLocation
                                        ? 'Memuat lokasi...'
                                        : (isInRange
                                              ? 'Dalam jangkauan absensi'
                                              : 'Di luar jangkauan absensi'),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Jarak ke titik lokasi: ${distanceToOffice.toStringAsFixed(1)} m',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: isProcessing ? null : onSubmit,
                        icon: isProcessing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.fingerprint),
                        label: Text(
                          isProcessing ? 'Memproses...' : 'Kirim Absensi',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
