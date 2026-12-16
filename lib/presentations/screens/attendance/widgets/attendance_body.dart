import 'dart:core';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

enum AttendanceActionType { checkIn, checkOut }

class AttendanceBody extends StatelessWidget {
  final bool isCameraInitialized;
  final CameraController? cameraController;
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final bool isProcessing;
  final String? checkInTimeText;
  final String? checkOutTimeText;
  final Future<void> Function()? onRefreshLocation;
  final Future<void> Function(
    AttendanceActionType actionType,
    XFile? capturedPhoto,
  )?
  onSubmitAction;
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
    this.checkInTimeText,
    this.checkOutTimeText,
    this.onRefreshLocation,
    this.onSubmitAction,
    this.onLookupEmployee,
    this.onAttendanceSubmitted,
  });

  bool get _hasCheckedIn =>
      checkInTimeText != null && checkInTimeText!.isNotEmpty;
  bool get _hasCheckedOut =>
      checkOutTimeText != null && checkOutTimeText!.isNotEmpty;

  Future<void> _openCameraPopup(
    BuildContext context,
    AttendanceActionType actionType,
  ) async {
    final controller = cameraController;
    if (!isCameraInitialized ||
        controller == null ||
        !controller.value.isInitialized) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kamera belum siap digunakan.')),
        );
      return;
    }

    final title = actionType == AttendanceActionType.checkIn
        ? 'Popup Kamera • Check-In'
        : 'Popup Kamera • Check-Out';

    final XFile? photo = await showDialog<XFile>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        bool isCapturing = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(title),
              contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(
                        aspectRatio: controller.value.aspectRatio > 0
                            ? 1 / controller.value.aspectRatio
                            : 3 / 4,
                        child: CameraPreview(controller),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isInRange
                          ? 'Lokasi sesuai (${distanceToOffice.toStringAsFixed(1)} m)'
                          : 'Di luar radius (${distanceToOffice.toStringAsFixed(1)} m)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isCapturing
                      ? null
                      : () => Navigator.of(dialogContext).pop(null),
                  child: const Text('Batal'),
                ),
                FilledButton.icon(
                  onPressed: isCapturing
                      ? null
                      : () async {
                          setDialogState(() => isCapturing = true);
                          try {
                            final captured = await controller.takePicture();
                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop(captured);
                            }
                          } catch (e) {
                            setDialogState(() => isCapturing = false);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal mengambil foto: $e'),
                                  ),
                                );
                            }
                          }
                        },
                  icon: isCapturing
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.camera_alt),
                  label: Text(isCapturing ? 'Mengambil...' : 'Ambil & Kirim'),
                ),
              ],
            );
          },
        );
      },
    );

    if (photo != null && onSubmitAction != null) {
      await onSubmitAction!(actionType, photo);
    }
  }

  Future<void> _onButtonPressed(
    BuildContext context,
    AttendanceActionType actionType,
  ) async {
    if (isProcessing) return;

    final alreadyDone = actionType == AttendanceActionType.checkIn
        ? _hasCheckedIn
        : _hasCheckedOut;

    if (alreadyDone) {
      final label = actionType == AttendanceActionType.checkIn
          ? 'Check-In'
          : 'Check-Out';
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '$label hari ini sudah tercatat. Status akan reset jam 00.00.',
            ),
          ),
        );
      return;
    }

    await _openCameraPopup(context, actionType);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final systemBottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = 96.0 + systemBottomInset;

    return RefreshIndicator(
      onRefresh: onRefreshLocation ?? () async {},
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
                        height: 320,
                        child:
                            (!isCameraInitialized || cameraController == null)
                            ? const Center(child: CircularProgressIndicator())
                            : CameraPreview(cameraController!),
                      ),
                    ),
                    const SizedBox(height: 12),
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
                                  const SizedBox(height: 6),
                                  Text(
                                    'Check-In: ${checkInTimeText ?? "Belum"}  •  Check-Out: ${checkOutTimeText ?? "Belum"}',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: isProcessing
                                  ? null
                                  : () => _onButtonPressed(
                                      context,
                                      AttendanceActionType.checkIn,
                                    ),
                              icon: Icon(
                                _hasCheckedIn ? Icons.check : Icons.login,
                              ),
                              label: Text(
                                _hasCheckedIn
                                    ? 'In $checkInTimeText'
                                    : 'Check-In',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: isProcessing
                                  ? null
                                  : () => _onButtonPressed(
                                      context,
                                      AttendanceActionType.checkOut,
                                    ),
                              icon: Icon(
                                _hasCheckedOut ? Icons.check : Icons.logout,
                              ),
                              label: Text(
                                _hasCheckedOut
                                    ? 'Out $checkOutTimeText'
                                    : 'Check-Out',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ],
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
