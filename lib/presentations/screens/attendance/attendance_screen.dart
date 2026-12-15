import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_end_drawer.dart';
import 'widgets/attendance_submission_service.dart';

class AttendanceScreen extends StatefulWidget {
  final String? shopId;

  const AttendanceScreen({super.key, this.shopId});

  @override
  State<AttendanceScreen> createState() => AttendanceScreenState();
}

class AttendanceScreenState extends State<AttendanceScreen>
    with WidgetsBindingObserver {
  static const String _screenName = 'attendance_screen';
  final AttendanceSubmissionService _submissionService =
      AttendanceSubmissionService();

  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isLoadingLocation = true;
  bool _isInRange = false;
  double _distanceToOffice = 0.0;
  bool _isProcessing = false;

  MatrixAppSource get _appSource => MatrixAppSource.matrixSphere;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    AppTelemetryService.instance.setCurrentRoute(_screenName);
    analyticsService.logScreenView(
      appKey: _appSource.key,
      appLabel: _appSource.label,
      screenName: _screenName,
      screenClass: 'AttendanceScreen',
    );

    _initCamera();
    _refreshLocation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive) {
      controller.dispose();
      if (mounted) {
        setState(() {
          _cameraController = null;
          _isCameraInitialized = false;
        });
      }
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        await AppTelemetryService.instance.recordLog(
          app: _appSource,
          level: TelemetryLogLevel.warning,
          message: 'Kamera tidak ditemukan di AttendanceScreen',
        );
        return;
      }

      final frontCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isCameraInitialized = true;
      });
    } catch (e, stack) {
      await AppTelemetryService.instance.recordCrash(
        app: _appSource,
        error: e,
        stackTrace: stack,
        reason: 'AttendanceScreen._initCamera gagal',
        fatal: false,
      );
    }
  }

  Future<void> _refreshLocation() async {
    final activeShopId = (widget.shopId ?? '').trim();
    if (!mounted) return;
    setState(() => _isLoadingLocation = true);

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw StateError('Layanan lokasi (GPS) perangkat tidak aktif.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Izin akses lokasi tidak diberikan.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      // Ambil koordinat & radius target dari RTDB (jika ada), atau pakai default
      double? targetLat;
      double? targetLng;
      double allowedRadiusMeters = 100.0;

      final configPath = activeShopId.isNotEmpty
          ? 'shops/$activeShopId'
          : 'attendance_config/matrix';
      final configMap = await rtdbService.getMap(configPath);
      if (configMap != null) {
        final rawLat = configMap['latitude'] ?? configMap['lat'];
        final rawLng = configMap['longitude'] ?? configMap['lng'];
        final rawRadius = configMap['radiusMeters'] ?? configMap['radius'];

        if (rawLat is num) targetLat = rawLat.toDouble();
        if (rawLng is num) targetLng = rawLng.toDouble();
        if (rawRadius is num && rawRadius > 0) {
          allowedRadiusMeters = rawRadius.toDouble();
        }
      }

      double distanceMeters = 0.0;
      bool inRange = true;

      if (targetLat != null && targetLng != null) {
        distanceMeters = Geolocator.distanceBetween(
          position.latitude,
          position.longitude,
          targetLat,
          targetLng,
        );
        inRange = distanceMeters <= allowedRadiusMeters;
      }

      if (!mounted) return;
      setState(() {
        _isLoadingLocation = false;
        _distanceToOffice = distanceMeters;
        _isInRange = inRange;
      });

      await analyticsService.logEvent(
        appKey: _appSource.key,
        appLabel: _appSource.label,
        eventName: 'attendance_location_refreshed',
        route: _screenName,
        params: <String, Object?>{
          'shop_id': activeShopId.isEmpty ? 'matrix' : activeShopId,
          'in_range': inRange,
          'distance_m': distanceMeters.round(),
          'radius_m': allowedRadiusMeters.round(),
        },
      );
    } catch (e, stack) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
          _isInRange = false;
        });
      }
      await AppTelemetryService.instance.recordCrash(
        app: _appSource,
        error: e,
        stackTrace: stack,
        reason: 'AttendanceScreen._refreshLocation gagal',
        fatal: false,
      );
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Gagal memuat lokasi: $e')));
      }
    }
  }

  Future<void> _handleAttendanceSubmitted(Map<dynamic, dynamic>? record) async {
    if (record == null) return;
    final uid = (record['employeeId'] ?? '').toString().trim();
    if (uid.isEmpty) return;

    final activeShopId = (widget.shopId ?? '').trim();
    final scopeKey = activeShopId.isNotEmpty ? 'shop_$activeShopId' : 'matrix';
    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    try {
      await rtdbService.setAttendanceRecord(
        scopeKey: scopeKey,
        uid: uid,
        dateKey: dateKey,
        attendanceData: Map<String, Object?>.from(record),
        shopId: activeShopId.isNotEmpty ? activeShopId : null,
      );

      await analyticsService.logEvent(
        appKey: _appSource.key,
        appLabel: _appSource.label,
        eventName: 'attendance_submitted',
        route: _screenName,
        params: <String, Object?>{
          'scope_key': scopeKey,
          'date_key': dateKey,
          'in_range': _isInRange,
          'distance_m': _distanceToOffice,
        },
      );
    } catch (e, stack) {
      await AppTelemetryService.instance.recordCrash(
        app: _appSource,
        error: e,
        stackTrace: stack,
        reason: 'Gagal menyimpan absensi ke RTDB',
        fatal: false,
        extra: <String, dynamic>{'scopeKey': scopeKey, 'dateKey': dateKey},
      );
      rethrow;
    }
  }

  void _handleSelectRoute(AttendanceDrawerRoute route) {
    switch (route) {
      case AttendanceDrawerRoute.companyProfile:
        AppNavigation.pushToCompanyProfile(context);
        break;
      case AttendanceDrawerRoute.attendanceHome:
      case AttendanceDrawerRoute.attendanceHistory:
      case AttendanceDrawerRoute.leaveRequest:
      case AttendanceDrawerRoute.settings:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AttendanceAppBar(
        onRefreshLocation: _refreshLocation,
        onOpenDrawer: () {},
        onOpenEndDrawer: () {},
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: AttendanceMainDrawer(
        activeRoute: AttendanceDrawerRoute.attendanceHistory,
        appVersion: '1.0.0',
        company: const AttendanceDrawerCompany(
          name: 'PT Matrix Sphere',
          taglineOrAddress: 'Operasional & Lapangan',
          bannerUrl: 'https://example.com/company-banner.jpg',
        ),
        user: const AttendanceDrawerUser(
          name: 'Budi Santoso',
          roleOrEmail: 'Teknisi • budi@contoh.co.id',
          avatarUrl: 'https://example.com/avatar.jpg',
        ),
        onSelectRoute: _handleSelectRoute,
        onLogout: () {},
      ),
      endDrawer: AttendanceEndDrawer(),
      body: RefreshIndicator(
        onRefresh: _refreshLocation,
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: AttendanceBody(
                  isCameraInitialized: _isCameraInitialized,
                  cameraController: _cameraController,
                  isLoadingLocation: _isLoadingLocation,
                  isInRange: _isInRange,
                  distanceToOffice: _distanceToOffice,
                  isProcessing: _isProcessing,
                  onSubmit: _isProcessing
                      ? null
                      : () async {
                          setState(() => _isProcessing = true);
                          try {
                            await analyticsService.logEvent(
                              appKey: _appSource.key,
                              appLabel: _appSource.label,
                              eventName: 'attendance_submit_tapped',
                              route: _screenName,
                            );
                            await _submissionService
                                .submitAttendance(
                                  appSource: _appSource,
                                  screenName: _screenName,
                                  shopId: widget.shopId,
                                  cameraController: _cameraController,
                                  isCameraInitialized: _isCameraInitialized,
                                  isInRange: _isInRange,
                                  distanceToOffice: _distanceToOffice,
                                );
                          } finally {
                            if (mounted) {
                              setState(() => _isProcessing = false);
                            }
                          }
                        },
                  onLookupEmployee: (code) async {
                    final trimmed = code.trim();
                    if (trimmed.isEmpty) return null;
                    return rtdbService.getMap('users/$trimmed');
                  },
                  onAttendanceSubmitted: _handleAttendanceSubmitted,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
