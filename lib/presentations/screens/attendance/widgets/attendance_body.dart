import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../data/attendance_data.dart';

enum AttendanceActionType { checkIn, checkOut }

class AttendanceBody extends StatefulWidget {
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final bool isProcessing;
  final String? checkInTimeText;
  final String? checkOutTimeText;
  final Future<void> Function()? onRefreshLocation;
  final Future<CameraController?> Function()? onRequestCamera;
  final Future<void> Function(CameraController? controller)? onReleaseCamera;
  final Future<void> Function(
    AttendanceActionType actionType,
    XFile? capturedPhoto,
  )? onSubmitAction;
  final Future<dynamic>? Function(String code)? onLookupEmployee;
  final Future<void> Function(Map<dynamic, dynamic>? record)?
      onAttendanceSubmitted;

  const AttendanceBody({
    super.key,
    this.isLoadingLocation = false,
    this.isInRange = true,
    this.distanceToOffice = AttendanceHardcodeData.defaultDistanceToOffice,
    this.isProcessing = false,
    this.checkInTimeText = AttendanceHardcodeData.defaultCheckInTime,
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
  late String? _localCheckIn = widget.checkInTimeText;
  late String? _localCheckOut = widget.checkOutTimeText;

  bool get _hasCheckedIn => _localCheckIn != null && _localCheckIn!.isNotEmpty;
  bool get _hasCheckedOut =>
      _localCheckOut != null && _localCheckOut!.isNotEmpty;

  Future<void> _openCameraPopup(
    BuildContext context,
    AttendanceActionType actionType,
  ) async {
    if (_isOpeningCamera) return;

    setState(() => _isOpeningCamera = true);
    CameraController? controller;

    try {
      controller = widget.onRequestCamera != null
          ? await widget.onRequestCamera!.call()
          : null;
      if (!context.mounted) return;

      final hasLiveCamera =
          controller != null && controller.value.isInitialized;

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
                        child: hasLiveCamera
                            ? AspectRatio(
                                aspectRatio: controller!.value.aspectRatio > 0
                                    ? 1 / controller.value.aspectRatio
                                    : 3 / 4,
                                child: CameraPreview(controller),
                              )
                            : Container(
                                height: 220,
                                color: Colors.black12,
                                alignment: Alignment.center,
                                child: const Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.face_retouching_natural, size: 56),
                                    SizedBox(height: 8),
                                    Text('Mode Hardcode • Simulasi Kamera'),
                                  ],
                                ),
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
                              final captured = hasLiveCamera
                                  ? await controller!.takePicture()
                                  : XFile('hardcode_selfie.jpg');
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

      if (photo != null) {
        if (widget.onSubmitAction != null) {
          await widget.onSubmitAction!(actionType, photo);
        }
        final now = TimeOfDay.now();
        final formatted =
            '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
        if (mounted) {
          setState(() {
            if (actionType == AttendanceActionType.checkIn) {
              _localCheckIn = formatted;
            } else {
              _localCheckOut = formatted;
            }
          });
        }
        await widget.onAttendanceSubmitted?.call({
          'employeeId': AttendanceHardcodeData.defaultEmployeeId,
          'action': actionType.name,
          'time': formatted,
        });
      }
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
                                        : (widget.isInRange
                                              ? 'Dalam jangkauan absensi'
                                              : 'Di luar jangkauan absensi'),
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Jarak ke titik lokasi: ${widget.distanceToOffice.toStringAsFixed(1)} m',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Check-In: ${_localCheckIn ?? "Belum"}  •  Check-Out: ${_localCheckOut ?? "Belum"}',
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
                                          ? 'In $_localCheckIn'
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
                                          ? 'Out $_localCheckOut'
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
