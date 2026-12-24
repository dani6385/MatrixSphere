import 'dart:async' as async;
import 'dart:core';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

enum AttendanceActionType { checkIn, checkOut }

class AttendanceBody extends StatefulWidget {
  final bool isLoadingLocation;
  final bool isInRange;
  final double distanceToOffice;
  final bool isProcessing;
  final String? checkInTimeText;
  final String? checkOutTimeText;
  final bool requireFaceDetectedToSubmit;
  final async.Future<void> Function()? onRefreshLocation;
  final async.Future<CameraController?> Function()? onRequestCamera;
  final async.Future<void> Function(CameraController? controller)?
  onReleaseCamera;
  final async.Future<void> Function(
    AttendanceActionType actionType,
    XFile? capturedPhoto,
  )?
  onSubmitAction;
  final Future<dynamic>? Function(String code)? onLookupEmployee;
  final async.Future<void> Function(Map<dynamic, dynamic>? record)?
  onAttendanceSubmitted;

  const AttendanceBody({
    super.key,
    required this.isLoadingLocation,
    required this.isInRange,
    required this.distanceToOffice,
    required this.isProcessing,
    this.checkInTimeText,
    this.checkOutTimeText,
    this.requireFaceDetectedToSubmit = true,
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
  AttendanceActionType? get _nextAction {
    if (!_hasCheckedIn) return AttendanceActionType.checkIn;
    if (!_hasCheckedOut) return AttendanceActionType.checkOut;
    return null;
  }

  async.Future<void> _openCameraPopup(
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
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Kamera gagal diinisialisasi.')),
          );
        return;
      }

      setState(() => _isOpeningCamera = false);

      final title = actionType == AttendanceActionType.checkIn
          ? 'Scan Wajah • Check-In'
          : 'Scan Wajah • Check-Out';

      final XFile? photo = await showDialog<XFile>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => _FaceScanCameraDialog(
          title: title,
          controller: controller!,
          isInRange: widget.isInRange,
          distanceToOffice: widget.distanceToOffice,
          requireFaceDetectedToSubmit: widget.requireFaceDetectedToSubmit,
        ),
      );

      if (photo != null && widget.onSubmitAction != null) {
        await widget.onSubmitAction!(actionType, photo);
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
                    Builder(
                      builder: (context) {
                        final nextAction = _nextAction;
                        final isCompleted = nextAction == null;
                        final actionLabel = _isOpeningCamera
                            ? 'Kamera...'
                            : (nextAction == AttendanceActionType.checkIn
                                  ? 'Check-In'
                                  : nextAction == AttendanceActionType.checkOut
                                  ? 'Check-Out'
                                  : 'Selesai (${widget.checkInTimeText} - ${widget.checkOutTimeText})');

                        return SizedBox(
                          height: 50,
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: (isBusy || isCompleted)
                                ? null
                                : () => _openCameraPopup(context, nextAction),
                            icon: Icon(
                              nextAction == AttendanceActionType.checkIn
                                  ? Icons.login
                                  : nextAction == AttendanceActionType.checkOut
                                  ? Icons.logout
                                  : Icons.check_circle,
                            ),
                            label: Text(
                              actionLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        );
                      },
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

class _FaceScanCameraDialog extends StatefulWidget {
  final String title;
  final CameraController controller;
  final bool isInRange;
  final double distanceToOffice;
  final bool requireFaceDetectedToSubmit;

  const _FaceScanCameraDialog({
    required this.title,
    required this.controller,
    required this.isInRange,
    required this.distanceToOffice,
    required this.requireFaceDetectedToSubmit,
  });

  @override
  State<_FaceScanCameraDialog> createState() => _FaceScanCameraDialogState();
}

class _FaceScanCameraDialogState extends State<_FaceScanCameraDialog> {
  late final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.fast,
      enableClassification: true,
    ),
  );

  bool _isDetecting = false;
  bool _isCapturing = false;
  bool _faceDetected = false;
  String _statusText = 'Mencari wajah di kamera...';
  DateTime _lastProcessed = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    async.unawaited(_startImageStream());
  }

  async.Future<void> _startImageStream() async {
    final ctrl = widget.controller;
    if (!ctrl.value.isInitialized || ctrl.value.isStreamingImages) return;

    try {
      await ctrl.startImageStream((CameraImage image) {
        final now = DateTime.now();
        if (_isDetecting || _isCapturing) return;
        if (now.difference(_lastProcessed).inMilliseconds < 250) return;

        _lastProcessed = now;
        _isDetecting = true;
        async.unawaited(_processCameraImage(image, ctrl));
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _statusText = 'Stream wajah tidak tersedia, tetap bisa ambil foto.';
        });
      }
    }
  }

  async.Future<void> _processCameraImage(
    CameraImage image,
    CameraController ctrl,
  ) async {
    try {
      final inputImage = _toInputImage(image, ctrl.description);
      if (inputImage == null) return;

      final faces = await _faceDetector.processImage(inputImage);
      if (!mounted) return;

      if (faces.isEmpty) {
        setState(() {
          _faceDetected = false;
          _statusText = 'Wajah belum terdeteksi. Arahkan ke bingkai.';
        });
        return;
      }

      if (faces.length > 1) {
        setState(() {
          _faceDetected = false;
          _statusText = 'Terdeteksi lebih dari 1 wajah. Pastikan sendiri.';
        });
        return;
      }

      final face = faces.first;
      final eyesOpen =
          (face.leftEyeOpenProbability == null ||
              face.leftEyeOpenProbability! >= 0.35) &&
          (face.rightEyeOpenProbability == null ||
              face.rightEyeOpenProbability! >= 0.35);

      setState(() {
        _faceDetected = eyesOpen;
        _statusText = eyesOpen
            ? 'Wajah terdeteksi • Siap Check-In/Out'
            : 'Buka mata agar scan wajah valid';
      });
    } catch (_) {
      // Abaikan frame yang gagal dikonversi agar stream tidak putus.
    } finally {
      _isDetecting = false;
    }
  }

  InputImage? _toInputImage(CameraImage image, CameraDescription description) {
    final rotation = InputImageRotationValue.fromRawValue(
      description.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (Platform.isAndroid && format != InputImageFormat.nv21) {
      return null;
    }

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  async.Future<void> _capturePhoto() async {
    if (_isCapturing) return;
    setState(() => _isCapturing = true);

    try {
      final ctrl = widget.controller;
      if (ctrl.value.isStreamingImages) {
        await ctrl.stopImageStream();
      }
      final captured = await ctrl.takePicture();
      if (mounted) {
        Navigator.of(context).pop(captured);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isCapturing = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Gagal mengambil foto: $e')));
      }
    }
  }

  @override
  void dispose() {
    final ctrl = widget.controller;
    if (ctrl.value.isInitialized && ctrl.value.isStreamingImages) {
      async.unawaited(ctrl.stopImageStream());
    }
    async.unawaited(_faceDetector.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit =
        !_isCapturing && (!widget.requireFaceDetectedToSubmit || _faceDetected);

    return AlertDialog(
      title: Text(widget.title),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(
                    aspectRatio: widget.controller.value.aspectRatio > 0
                        ? 1 / widget.controller.value.aspectRatio
                        : 3 / 4,
                    child: CameraPreview(widget.controller),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 170,
                      height: 220,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: _faceDetected
                              ? Colors.greenAccent
                              : Colors.white70,
                          width: 3,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _statusText,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: _faceDetected ? Colors.green.shade700 : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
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
          onPressed: _isCapturing
              ? null
              : () => Navigator.of(context).pop(null),
          child: const Text('Batal'),
        ),
        FilledButton.icon(
          onPressed: canSubmit ? _capturePhoto : null,
          icon: _isCapturing
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.face_retouching_natural),
          label: Text(_isCapturing ? 'Mengambil...' : 'Ambil & Kirim'),
        ),
      ],
    );
  }
}
