import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:shared_core/core/sync_controller.dart';

import 'data/attendance_data.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_end_drawer.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_submission_service.dart';

class AttendanceScreen extends StatefulWidget {
  final String? checkInTimeText;
  final String? checkOutTimeText;
  final ValueChanged<AttendanceDrawerRoute>? onSelectDrawerRoute;
  final VoidCallback? onLogout;

  const AttendanceScreen({
    super.key,
    this.checkInTimeText = AttendanceHardcodeData.defaultCheckInTime,
    this.checkOutTimeText,
    this.onSelectDrawerRoute,
    this.onLogout,
  });

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final SyncController _syncController = SyncController();
  final AttendanceSubmissionService _submissionService =
      AttendanceSubmissionService();

  bool _isLoadingLocation = false;
  bool _isInRange = true;
  double _distanceToOffice = AttendanceHardcodeData.defaultDistanceToOffice;
  String? _checkInTime;
  String? _checkOutTime;
  final List<Map<String, dynamic>> _submittedLogs = [];

  @override
  void initState() {
    super.initState();
    _checkInTime = widget.checkInTimeText;
    _checkOutTime = widget.checkOutTimeText;
  }

  @override
  void dispose() {
    _syncController.dispose();
    super.dispose();
  }

  Future<void> _refreshLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      await _syncController.run(() async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        if (!mounted) return;
        setState(() {
          _distanceToOffice = AttendanceHardcodeData.defaultDistanceToOffice;
          _isInRange =
              _distanceToOffice <= AttendanceHardcodeData.maxRadiusMeters;
        });
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal refresh lokasi: ${_syncController.lastError}'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
      }
    }
  }

  Future<void> _handleSubmitAction(
    AttendanceActionType actionType,
    XFile? capturedPhoto,
  ) async {
    final now = TimeOfDay.now();
    final formattedTime =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    await _syncController.run(() async {
      final result = await _submissionService.submitAttendance(
        appSource: 'matrixsphere',
        screenName: 'attendance_screen',
        shopId: AttendanceHardcodeData.defaultShopId,
        employeeId: AttendanceHardcodeData.defaultEmployeeId,
        employeeName: AttendanceHardcodeData.defaultEmployeeName,
        isInRange: _isInRange,
        distanceToOffice: _distanceToOffice,
        latitude: AttendanceHardcodeData.defaultLatitude,
        longitude: AttendanceHardcodeData.defaultLongitude,
        onSubmitted: (record) async {
          record['actionType'] = actionType.name;
          record['time'] = formattedTime;
          if (capturedPhoto != null) {
            record['localPhotoPath'] = capturedPhoto.path;
          }
          _submittedLogs.insert(0, record);
        },
      );

      if (!mounted) return;
      setState(() {
        if (actionType == AttendanceActionType.checkIn) {
          _checkInTime = formattedTime;
        } else {
          _checkOutTime = formattedTime;
        }
      });

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.message)));
    });
  }

  void _handleDrawerRoute(AttendanceDrawerRoute route) {
    if (widget.onSelectDrawerRoute != null) {
      widget.onSelectDrawerRoute!(route);
      return;
    }

    final message = switch (route) {
      AttendanceDrawerRoute.attendanceHome => 'Sudah di Absensi Hari Ini',
      AttendanceDrawerRoute.attendanceHistory =>
        'Riwayat tersimpan: ${_submittedLogs.length + AttendanceHardcodeData.sampleHistory.length} data',
      AttendanceDrawerRoute.leaveRequest =>
        'Pengajuan izin/cuti (mode hardcode)',
      AttendanceDrawerRoute.companyProfile =>
        AttendanceHardcodeData.defaultCompanyName,
      AttendanceDrawerRoute.settings =>
        'Radius maks: ${AttendanceHardcodeData.maxRadiusMeters} m',
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _syncController,
      builder: (context, _) {
        final isSyncing = _syncController.isSyncing;

        return Scaffold(
          key: _scaffoldKey,
          appBar: AttendanceAppBar(
            onRefreshLocation: _refreshLocation,
            onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
          ),
          drawer: AttendanceMainDrawer(
            activeRoute: AttendanceDrawerRoute.attendanceHome,
            onSelectRoute: _handleDrawerRoute,
            onLogout: widget.onLogout,
          ),
          endDrawer: const AttendanceEndDrawer(),
          body: AttendanceBody(
            isLoadingLocation: _isLoadingLocation,
            isInRange: _isInRange,
            distanceToOffice: _distanceToOffice,
            isProcessing: isSyncing,
            checkInTimeText: _checkInTime,
            checkOutTimeText: _checkOutTime,
            onRefreshLocation: _refreshLocation,
            onSubmitAction: _handleSubmitAction,
          ),
        );
      },
    );
  }
}
