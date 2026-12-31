import 'dart:core';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

enum AttendanceActionType { checkIn, checkOut }

class AttendanceBody extends StatefulWidget {
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final double? currentLatitude;
  final double? currentLongitude;
  final double? targetLatitude;
  final double? targetLongitude;
  final double allowedRadiusMeters;
  final String? locationError;
  final bool isProcessing;
  final String? checkInTimeText;
  final String? checkOutTimeText;
  final Future<void> Function()? onRefreshLocation;
  final Future<CameraController?> Function()? onRequestCamera;
  final Future<void> Function(CameraController? controller)? onReleaseCamera;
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
    required this.isLoadingLocation,
    required this.isInRange,
    required this.distanceToOffice,
    this.currentLatitude,
    this.currentLongitude,
    this.targetLatitude,
    this.targetLongitude,
    this.allowedRadiusMeters = 100.0,
    this.locationError,
    required this.isProcessing,
    this.checkInTimeText,
    this.checkOutTimeText,
    this.onRefreshLocation,
    this.onRequestCamera,
    this.onReleaseCamera,
    this.onSubmitAction,
    this.onLookupEmployee,
    this.onAttendanceSubmitted,
  });

  @override
  State<AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends State<AttendanceBody> {
  bool _isOpeningCamera = false;

  bool get _hasCheckedIn =>
      widget.checkInTimeText != null && widget.checkInTimeText!.isNotEmpty;
  bool get _hasCheckedOut =>
      widget.checkOutTimeText != null && widget.checkOutTimeText!.isNotEmpty;

  Future<void> _openCameraPopup(
    BuildContext context,
    AttendanceActionType actionType,
  ) async {
    if (_isOpeningCamera || widget.onRequestCamera == null) return;

    setState(() => _isOpeningCamera = true);
    CameraController? controller;

    try {
      controller = await widget.onRequestCamera!.call();
      if (!context.mounted) return;

      if (controller == null || !controller.value.isInitialized) {
        showCenterSnackBar(
          context,
          'Kamera gagal diinisialisasi.',
          isError: true,
        );
        return;
      }

      setState(() => _isOpeningCamera = false);

      final title = actionType == AttendanceActionType.checkIn
          ? 'Popup Kamera • Check-In'
          : 'Popup Kamera • Check-Out';

      final activeController = controller;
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
                          aspectRatio: activeController.value.aspectRatio > 0
                              ? 1 / activeController.value.aspectRatio
                              : 3 / 4,
                          child: CameraPreview(activeController),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        widget.isInRange
                            ? 'Lokasi sesuai (${widget.distanceToOffice.toStringAsFixed(1)} m)'
                            : 'Di luar radius (${widget.distanceToOffice.toStringAsFixed(1)} m)',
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
                              final captured = await activeController
                                  .takePicture();
                              if (dialogContext.mounted) {
                                Navigator.of(dialogContext).pop(captured);
                              }
                            } catch (e) {
                              setDialogState(() => isCapturing = false);
                              if (context.mounted) {
                                showCenterSnackBar(
                                  context,
                                  'Gagal mengambil foto: $e',
                                  isError: true,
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

      if (photo != null && widget.onSubmitAction != null) {
        await widget.onSubmitAction!(actionType, photo);
      }
    } on StateError catch (e) {
      if (!context.mounted) return;
      showCenterSnackBar(
        context,
        e.message,
        isError: true,
        duration: const Duration(seconds: 5),
      );
    } on CameraException catch (e) {
      if (!context.mounted) return;
      final code = e.code.toLowerCase();
      final msg = code.contains('notfound')
          ? 'Kamera tidak ditemukan pada perangkat ini. Pastikan webcam aktif dan diizinkan.'
          : code.contains('denied')
          ? 'Izin kamera belum diberikan. Izinkan akses kamera di pengaturan browser/perangkat.'
          : 'Gagal membuka kamera: ${e.description ?? e.code}';
      showCenterSnackBar(
        context,
        msg,
        isError: true,
        duration: const Duration(seconds: 5),
      );
    } catch (e) {
      if (!context.mounted) return;
      showCenterSnackBar(
        context,
        'Kamera tidak dapat dibuka: $e',
        isError: true,
      );
    } finally {
      if (widget.onReleaseCamera != null) {
        await widget.onReleaseCamera!.call(controller);
      } else if (controller != null) {
        await controller.dispose();
      }
      if (mounted) {
        setState(() => _isOpeningCamera = false);
      }
    }
  }

  Future<void> _onButtonPressed(
    BuildContext context,
    AttendanceActionType actionType,
  ) async {
    if (widget.isProcessing || _isOpeningCamera) return;

    final alreadyDone = actionType == AttendanceActionType.checkIn
        ? _hasCheckedIn
        : _hasCheckedOut;

    if (alreadyDone) {
      final label = actionType == AttendanceActionType.checkIn
          ? 'Check-In'
          : 'Check-Out';
      if (!context.mounted) return;
      showCenterSnackBar(
        context,
        '$label hari ini sudah tercatat. Status akan reset jam 00.00.',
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
    final isBusy = widget.isProcessing || _isOpeningCamera;

    return RefreshIndicator(
      onRefresh: widget.onRefreshLocation ?? () async {},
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
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Icon(
                              widget.isLoadingLocation
                                  ? Icons.my_location
                                  : (widget.isInRange
                                        ? Icons.check_circle
                                        : Icons.location_off),
                              color: widget.isLoadingLocation
                                  ? theme.colorScheme.primary
                                  : (widget.isInRange
                                        ? Colors.green
                                        : Colors.red),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.isLoadingLocation
                                        ? 'Memuat lokasi...'
                                        : widget.locationError != null
                                        ? widget.locationError!
                                        : (widget.targetLatitude == null ||
                                              widget.targetLongitude == null)
                                        ? 'Koordinat target belum diatur di Profil Perusahaan'
                                        : (widget.isInRange
                                              ? 'Dalam jangkauan absensi'
                                              : 'Di luar jangkauan absensi'),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    (widget.currentLatitude != null &&
                                            widget.currentLongitude != null)
                                        ? 'Lokasi Anda: ${widget.currentLatitude!.toStringAsFixed(6)}, ${widget.currentLongitude!.toStringAsFixed(6)}'
                                        : 'Lokasi Anda: Belum terbaca',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    (widget.targetLatitude != null &&
                                            widget.targetLongitude != null)
                                        ? 'Titik Target: ${widget.targetLatitude!.toStringAsFixed(6)}, ${widget.targetLongitude!.toStringAsFixed(6)} (radius ${widget.allowedRadiusMeters.toStringAsFixed(0)} m)'
                                        : 'Titik Target: Belum diatur',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  Text(
                                    'Jarak ke titik lokasi: ${widget.distanceToOffice.toStringAsFixed(1)} m',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Check-In: ${widget.checkInTimeText ?? "Belum"}  •  Check-Out: ${widget.checkOutTimeText ?? "Belum"}',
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
                              onPressed: isBusy
                                  ? null
                                  : () => _onButtonPressed(
                                      context,
                                      AttendanceActionType.checkIn,
                                    ),
                              icon: Icon(
                                _hasCheckedIn ? Icons.check : Icons.login,
                              ),
                              label: Text(
                                _isOpeningCamera
                                    ? 'Kamera...'
                                    : (_hasCheckedIn
                                          ? 'In ${widget.checkInTimeText}'
                                          : 'Check-In'),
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
                              onPressed: isBusy
                                  ? null
                                  : () => _onButtonPressed(
                                      context,
                                      AttendanceActionType.checkOut,
                                    ),
                              icon: Icon(
                                _hasCheckedOut ? Icons.check : Icons.logout,
                              ),
                              label: Text(
                                _isOpeningCamera
                                    ? 'Kamera...'
                                    : (_hasCheckedOut
                                          ? 'Out ${widget.checkOutTimeText}'
                                          : 'Check-Out'),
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