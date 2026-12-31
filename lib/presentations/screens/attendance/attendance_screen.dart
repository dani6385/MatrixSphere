import 'dart:async';

import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import 'widgets/attendance_appbar.dart';
import 'widgets/attendance_body.dart';
import 'widgets/attendance_main_drawer.dart';
import 'widgets/attendance_end_drawer.dart';
import 'widgets/attendance_submission_service.dart';

class AttendanceScreen extends StatefulWidget {
  final String? shopId;
  final MatrixAppSource appSource;

  const AttendanceScreen({
    super.key,
    this.shopId,
    this.appSource = MatrixAppSource.matrixSphere,
  });

  @override
  State<AttendanceScreen> createState() => AttendanceScreenState();
}

class AttendanceScreenState extends State<AttendanceScreen>
    with WidgetsBindingObserver {
  static const String _screenName = 'attendance_screen';
  final AttendanceSubmissionService _submissionService =
      AttendanceSubmissionService();
  final CameraLifecycleGuard _cameraGuard = CameraLifecycleGuard();

  CameraController? _cameraController;
  bool _isCameraInitialized = false;
  bool _isLoadingLocation = true;
  bool _isInRange = false;
  double _distanceToOffice = 0.0;
  double? _currentLatitude;
  double? _currentLongitude;
  double? _targetLatitude;
  double? _targetLongitude;
  double _allowedRadiusMeters = 100.0;
  String? _locationError;
  bool _isProcessing = false;
  AttendanceDrawerCompany? _drawerCompany;
  AttendanceDrawerUser? _drawerUser;

  MatrixAppSource get _appSource => widget.appSource;
  String get _activeShopId => (widget.shopId ?? '').trim();
  bool get _isSellerScope =>
      _appSource == MatrixAppSource.sellerSphere || _activeShopId.isNotEmpty;
  String get _attendanceScopeKey =>
      _activeShopId.isNotEmpty ? 'shops/$_activeShopId' : 'matrix';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadDrawerContext());
    unawaited(_handleRefreshLocation(showErrorSnack: false));
  }

  @override
  void didUpdateWidget(covariant AttendanceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shopId != widget.shopId ||
        oldWidget.appSource != widget.appSource) {
      unawaited(_loadDrawerContext());
      unawaited(_handleRefreshLocation(showErrorSnack: false));
    }
  }

  Future<void> _handleRefreshLocation({bool showErrorSnack = true}) async {
    try {
      await refreshLocation();
    } catch (e) {
      if (!mounted || !showErrorSnack) return;
      final message = e is StateError ? e.message : 'Gagal memuat lokasi: $e';
      showCenterSnackBar(context, message, isError: true);
    }
  }

  String? _readNonEmpty(Object? raw) {
    if (raw == null) return null;
    final text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  Future<Map<String, dynamic>?> _safeGetMap(String path) async {
    try {
      return await rtdbService.getMap(path);
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadDrawerContext() async {
    final activeShopId = _activeShopId;
    final isSeller = _isSellerScope;
    final currentUser = FirebaseAuth.instance.currentUser;

    Map<String, dynamic>? companyMap;
    if (isSeller && activeShopId.isNotEmpty) {
      companyMap =
          await _safeGetMap('shopId/$activeShopId/company_profile') ??
          await _safeGetMap('shopId/$activeShopId');
    } else {
      companyMap =
          await _safeGetMap('matrix/company_profile') ??
          await _safeGetMap('company_profile');
    }

    Map<String, dynamic>? userMap;
    Map<String, dynamic>? accessMap;
    if (currentUser != null) {
      final results = await Future.wait<Map<String, dynamic>?>([
        _safeGetMap('users/${currentUser.uid}'),
        _safeGetMap('uid_access/${currentUser.uid}'),
      ]);
      userMap = results[0];
      accessMap = results[1];
    }

    final fallbackCompanyName = isSeller
        ? (activeShopId.isNotEmpty ? activeShopId : 'Seller Sphere')
        : 'Matrix Sphere';
    final company = AttendanceDrawerCompany(
      name:
          _readNonEmpty(companyMap?['name']) ??
          _readNonEmpty(companyMap?['companyName']) ??
          fallbackCompanyName,
      taglineOrAddress:
          _readNonEmpty(companyMap?['tagline']) ??
          _readNonEmpty(companyMap?['industry']) ??
          _readNonEmpty(companyMap?['address']),
      bannerUrl:
          _readNonEmpty(companyMap?['bannerUrl']) ??
          _readNonEmpty(companyMap?['banner_url']),
      logoUrl:
          _readNonEmpty(companyMap?['logoUrl']) ??
          _readNonEmpty(companyMap?['logo_url']),
    );

    final userName =
        _readNonEmpty(userMap?['displayName']) ??
        _readNonEmpty(userMap?['name']) ??
        _readNonEmpty(currentUser?.displayName) ??
        _readNonEmpty(currentUser?.email) ??
        'Pengguna';
    final activeDivisions = isSeller
        ? parseDivisionIds(
            (accessMap?['sellerDivisions'] is Map && activeShopId.isNotEmpty)
                ? (accessMap!['sellerDivisions'] as Map)[activeShopId]
                : accessMap?['sellerDivisions'],
          )
        : parseDivisionIds(accessMap?['divisions']);
    final sortedDivisions = activeDivisions.toList()..sort();
    final roleLabel = sortedDivisions.isNotEmpty
        ? 'Divisi ${sortedDivisions.join(', ')}'
        : (_readNonEmpty(userMap?['role']) ?? (isSeller ? 'Seller' : 'Matrix'));
    final email =
        _readNonEmpty(userMap?['email']) ?? _readNonEmpty(currentUser?.email);
    final roleOrEmail = [
      if (roleLabel.isNotEmpty) roleLabel,
      if (email != null && email.isNotEmpty) email,
    ].join(' • ');
    final user = AttendanceDrawerUser(
      name: userName,
      roleOrEmail: roleOrEmail.isEmpty ? null : roleOrEmail,
      avatarUrl:
          _readNonEmpty(userMap?['photoUrl']) ??
          _readNonEmpty(userMap?['photoURL']) ??
          _readNonEmpty(userMap?['avatarUrl']) ??
          _readNonEmpty(currentUser?.photoURL),
    );

    if (!mounted) return;
    setState(() {
      _drawerCompany = company;
      _drawerUser = user;
    });
  }

  Future<void> _handleLogout() async {
    matrixSessionAuth.signOutSession();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    AppNavigation.goToLogin(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraGuard.markDisposing();

    final controller = _cameraController;
    _cameraController = null;
    _isCameraInitialized = false;

    unawaited(_cameraGuard.enqueueDispose(controller).catchError((_) {}));
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraGuard.isDisposed) return;

    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _cameraGuard.nextGeneration();
      final controller = _cameraController;
      _cameraController = null;

      if (mounted && _isCameraInitialized) {
        setState(() => _isCameraInitialized = false);
      }

      unawaited(_cameraGuard.enqueueDispose(controller).catchError((_) {}));
    } else if (state == AppLifecycleState.resumed) {
      unawaited(_initCamera());
    }
  }

  Future<void> _initCamera() async {
    final gen = _cameraGuard.nextGeneration();
    CameraController? controller;

    try {
      final cameras = await availableCameras();
      if (!_cameraGuard.isCurrentGeneration(gen) ||
          !mounted ||
          cameras.isEmpty) {
        return;
      }

      final frontCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();

      if (!_cameraGuard.isCurrentGeneration(gen) || !mounted) {
        await _cameraGuard.disposeSafely(controller);
        return;
      }

      final previous = _cameraController;
      _cameraController = controller;
      setState(() => _isCameraInitialized = true);

      if (previous != null && previous != controller) {
        unawaited(_cameraGuard.enqueueDispose(previous).catchError((_) {}));
      }
    } catch (e, st) {
      await _cameraGuard.disposeSafely(controller);
      if (_cameraGuard.isCurrentGeneration(gen) && mounted) {
        setState(() {
          _cameraController = null;
          _isCameraInitialized = false;
        });
      }
      unawaited(
        UnifiedService.instance
            .recordLog(
              app: _appSource,
              level: TelemetryLogLevel.warning,
              message: 'Gagal inisialisasi kamera di AttendanceScreen: $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
    }
  }

  Future<void> _handleReleaseCamera(CameraController? controller) async {
    await _cameraGuard.enqueueDispose(controller);
  }

  String _mapCameraErrorMessage(CameraException e) {
    final code = e.code.toLowerCase();
    if (code.contains('notfound')) {
      return 'Kamera tidak ditemukan pada perangkat ini. '
          'Pastikan webcam terpasang dan tidak sedang dipakai aplikasi lain.';
    }
    if (code.contains('accessdenied') || code.contains('denied')) {
      return 'Izin penggunaan kamera belum diberikan. '
          'Aktifkan izin kamera pada pengaturan browser atau perangkat Anda.';
    }
    if (code.contains('restricted')) {
      return 'Akses kamera dibatasi oleh perangkat atau kebijakan browser.';
    }
    return 'Gagal membuka kamera: ${e.description ?? e.code}';
  }

  Future<CameraController?> _handleRequestCamera() async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw StateError(
          'Kamera tidak ditemukan pada perangkat ini. '
          'Pastikan webcam terpasang dan izin kamera aktif.',
        );
      }

      final frontCamera = cameras.firstWhere(
        (cam) => cam.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      return controller;
    } on CameraException catch (e, st) {
      await _cameraGuard.disposeSafely(controller);
      unawaited(
        UnifiedService.instance
            .recordLog(
              app: _appSource,
              level: TelemetryLogLevel.warning,
              message: 'Kamera gagal diakses di AttendanceScreen: ${e.code}',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      throw StateError(_mapCameraErrorMessage(e));
    } catch (e, st) {
      await _cameraGuard.disposeSafely(controller);
      unawaited(
        UnifiedService.instance
            .recordLog(
              app: _appSource,
              level: TelemetryLogLevel.warning,
              message: 'Gagal menyiapkan kamera di AttendanceScreen: $e',
              error: e,
              stackTrace: st,
            )
            .catchError((_) {}),
      );
      rethrow;
    }
  }

  Future<void> refreshLocation() async {
    final activeShopId = _activeShopId;
    if (!mounted) return;
    setState(() {
      _isLoadingLocation = true;
      _locationError = null;
    });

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
        throw StateError(
          permission == LocationPermission.deniedForever
              ? 'Izin akses lokasi ditolak permanen. Aktifkan di pengaturan perangkat/browser.'
              : 'Izin akses lokasi tidak diberikan.',
        );
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );

      double? targetLat;
      double? targetLng;
      double allowedRadiusMeters = 100.0;

      double? parseDouble(Object? raw) {
        if (raw is num) return raw.toDouble();
        if (raw is String) {
          return double.tryParse(raw.trim().replaceAll(',', '.'));
        }
        return null;
      }

      // Prioritas path titik koordinat:
      // - Pekerja Seller: Company Seller -> attendance_config toko -> root toko
      // - Pekerja Matrix: Company Profile Matrix -> attendance_config/matrix
      final candidatePaths = (_isSellerScope && activeShopId.isNotEmpty)
          ? <String>[
              'shopId/$activeShopId/company_profile',
              'shopId/$activeShopId/attendance_config',
              'shopId/$activeShopId',
            ]
          : <String>[
              'matrix/company_profile',
              'attendance_config/matrix',
            ];

      for (final path in candidatePaths) {
        Map<String, dynamic>? configMap;
        try {
          configMap = await rtdbService.getMap(path);
        } catch (_) {
          continue;
        }
        if (configMap == null || configMap.isEmpty) continue;

        final parsedLat = parseDouble(configMap['latitude'] ?? configMap['lat']);
        final parsedLng = parseDouble(configMap['longitude'] ?? configMap['lng']);
        final parsedRadius = parseDouble(
          configMap['radiusMeters'] ?? configMap['radius'],
        );

        if (parsedRadius != null && parsedRadius > 0) {
          allowedRadiusMeters = parsedRadius;
        }
        if (parsedLat != null && parsedLng != null) {
          targetLat = parsedLat;
          targetLng = parsedLng;
          break;
        }
      }

      double distanceMeters = 0.0;
      bool inRange = false;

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
        _locationError = null;
        _currentLatitude = position.latitude;
        _currentLongitude = position.longitude;
        _targetLatitude = targetLat;
        _targetLongitude = targetLng;
        _allowedRadiusMeters = allowedRadiusMeters;
        _distanceToOffice = distanceMeters;
        _isInRange = inRange;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingLocation = false;
        _locationError = e is StateError ? e.message : e.toString();
      });
      rethrow;
    }
  }

  Future<CameraController?> tryCreateCameraController({
    CameraLensDirection preferredLens = CameraLensDirection.front,
    ResolutionPreset resolution = ResolutionPreset.medium,
  }) async {
    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return null;

      final selected = cameras.firstWhere(
        (cam) => cam.lensDirection == preferredLens,
        orElse: () => cameras.first,
      );

      controller = CameraController(
        selected,
        resolution,
        enableAudio: false,
      );
      await controller.initialize();
      return controller;
    } on CameraException catch (e) {
      await _cameraGuard.disposeSafely(controller);
      if (kDebugMode) {
        debugPrint('[CAMERA] ${e.code}: ${e.description}');
      }
      return null;
    } catch (_) {
      await _cameraGuard.disposeSafely(controller);
      return null;
    }
  }

  Future<void> _handleAttendanceSubmitted(Map<dynamic, dynamic>? record) async {
    if (record == null) return;
    final uid = (record['employeeId'] ?? '').toString().trim();
    if (uid.isEmpty) return;

    final activeShopId = _activeShopId;
    if (_appSource == MatrixAppSource.sellerSphere && activeShopId.isEmpty) {
      throw StateError('Shop ID aktif belum tersedia untuk absensi Seller.');
    }

    final now = DateTime.now();
    final dateKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await rtdbService.setAttendanceRecord(
      scopeKey: _attendanceScopeKey,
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
    if (_appSource == MatrixAppSource.sellerSphere && _activeShopId.isEmpty) {
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Shop ID aktif tidak ditemukan untuk absensi Seller.',
        isError: true,
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final result = await _submissionService.submitAttendance(
        appSource: _appSource,
        screenName: _screenName,
        shopId: _activeShopId.isNotEmpty ? _activeShopId : null,
        cameraController: _cameraController,
        isCameraInitialized: _isCameraInitialized,
        isInRange: _isInRange,
        distanceToOffice: _distanceToOffice,
      );

      final record = result.record == null
          ? null
          : <String, Object?>{
              ...result.record!,
              'actionType': actionType.name,
              if (capturedPhoto != null &&
                  !result.record!.containsKey('localPhotoPath'))
                'localPhotoPath': capturedPhoto.path,
            };
      await _handleAttendanceSubmitted(record);
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  void _handleSelectRoute(AttendanceDrawerRoute route) {
    switch (route) {
      case AttendanceDrawerRoute.companyProfile:
        AppNavigation.pushToCompanyProfile(context);
        break;
      case AttendanceDrawerRoute.attendanceHistory:
        AppNavigation.pushToAttendanceHistory(context);
        break;
      case AttendanceDrawerRoute.settings:
        AppNavigation.openSettings(context);
        break;
      case AttendanceDrawerRoute.attendanceHome:
      case AttendanceDrawerRoute.leaveRequest:
        break;
    }
  }

  AttendanceDrawerCompany get _resolvedCompany {
    if (_drawerCompany != null) return _drawerCompany!;
    return AttendanceDrawerCompany(
      name: _isSellerScope
          ? (_activeShopId.isNotEmpty ? _activeShopId : 'Seller Sphere')
          : 'Matrix Sphere',
    );
  }

  AttendanceDrawerUser get _resolvedUser {
    if (_drawerUser != null) return _drawerUser!;
    final currentUser = FirebaseAuth.instance.currentUser;
    return AttendanceDrawerUser(
      name:
          _readNonEmpty(currentUser?.displayName) ??
          _readNonEmpty(currentUser?.email) ??
          'Pengguna',
      roleOrEmail: _readNonEmpty(currentUser?.email),
      avatarUrl: _readNonEmpty(currentUser?.photoURL),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AttendanceAppBar(
        onRefreshLocation: () => unawaited(_handleRefreshLocation()),
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: AttendanceMainDrawer(
        activeRoute: AttendanceDrawerRoute.attendanceHome,
        company: _resolvedCompany,
        user: _resolvedUser,
        onSelectRoute: _handleSelectRoute,
        onLogout: () => unawaited(_handleLogout()),
      ),
      endDrawer: AttendanceEndDrawer(),
      body: AttendanceBody(
        isLoadingLocation: _isLoadingLocation,
        isInRange: _isInRange,
        distanceToOffice: _distanceToOffice,
        currentLatitude: _currentLatitude,
        currentLongitude: _currentLongitude,
        targetLatitude: _targetLatitude,
        targetLongitude: _targetLongitude,
        allowedRadiusMeters: _allowedRadiusMeters,
        locationError: _locationError,
        isProcessing: _isProcessing,
        onRefreshLocation: _handleRefreshLocation,
        onRequestCamera: _handleRequestCamera,
        onReleaseCamera: _handleReleaseCamera,
        onSubmitAction: _handleSubmitAttendance,
        onLookupEmployee: (code) async {
          final trimmed = code.trim();
          if (trimmed.isEmpty) return null;
          if (_isSellerScope && _activeShopId.isNotEmpty) {
            final emp = await rtdbService.getMap(
              'shopId/$_activeShopId/employees/$trimmed',
            );
            if (emp != null) return emp;
          }
          return rtdbService.getMap('users/$trimmed');
        },
        onAttendanceSubmitted: _handleAttendanceSubmitted,
      ),
    );
  }
}
