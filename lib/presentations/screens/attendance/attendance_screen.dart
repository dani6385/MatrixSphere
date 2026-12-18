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

    _initCamera();
    refreshLocation();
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
    final cameras = await availableCameras();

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
  }

  Future<CameraController?> _handleRequestCamera() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) return null;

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
    return controller;
  }

  Future<void> _handleReleaseCamera(CameraController? controller) async {
    if (controller == null) return;
    try {
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> refreshLocation() async {
    final activeShopId = (widget.shopId ?? '').trim();
    if (!mounted) return;
    setState(() => _isLoadingLocation = true);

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
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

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

      await rtdbService.setAttendanceRecord(
        scopeKey: scopeKey,
        uid: uid,
        dateKey: dateKey,
        attendanceData: Map<String, Object?>.from(record),
        shopId: activeShopId.isNotEmpty ? activeShopId : null,
      );

  }

  Future<void> _handleSubmitAttendance(
    AttendanceActionType actionType,
    XFile? capturedPhoto,
  ) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);
    
      await _submissionService.submitAttendance(
        appSource: _appSource,
        screenName: _screenName,
        shopId: widget.shopId,
        cameraController: _cameraController,
        isCameraInitialized: _isCameraInitialized,
        isInRange: _isInRange,
        distanceToOffice: _distanceToOffice,
      );
    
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
      appBar: AttendanceAppBar(onRefreshLocation: () {}),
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
      body: AttendanceBody(
        isLoadingLocation: _isLoadingLocation,
        isInRange: _isInRange,
        distanceToOffice: _distanceToOffice,
        isProcessing: _isProcessing,
        /*checkInTimeText: _checkInTimeText,
        checkOutTimeText: _checkOutTimeText,
        onRefreshLocation: _handleRefreshLocation,*/
        onRequestCamera: _handleRequestCamera,
        onReleaseCamera: _handleReleaseCamera,
        onSubmitAction: _handleSubmitAttendance,
        onLookupEmployee: (code) async {
          final trimmed = code.trim();
          if (trimmed.isEmpty) return null;
          return rtdbService.getMap('users/$trimmed');
        },
        onAttendanceSubmitted: _handleAttendanceSubmitted,
      ),
    );
  }
}
