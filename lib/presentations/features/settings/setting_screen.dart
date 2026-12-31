import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/division_access.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

import 'widgets/setting_appbar.dart';
import 'widgets/setting_body.dart';

class SettingScreen extends StatefulWidget {
  final String? targetUid;
  final String companyPath;
  final MatrixAppSource appSource;
  final ValueChanged<ThemeMode>? onThemeModeChanged;
  final VoidCallback? onLogout;

  const SettingScreen({
    super.key,
    this.targetUid,
    this.companyPath = 'company_profile',
    this.appSource = MatrixAppSource.matrixSphere,
    this.onThemeModeChanged,
    this.onLogout,
  });

  @override
  State<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends State<SettingScreen> {
  final UnifiedService _unifiedService = UnifiedService.instance;

  SettingPreferencesData _preferences = const SettingPreferencesData();
  Set<int> _divisions = const <int>{};

  bool get _canExportTelemetry =>
      _divisions.contains(DivisionAccess.auditor) ||
      _divisions.contains(DivisionAccess.itTelemetryDelete);
  bool get _canEditCompany =>
      _divisions.contains(DivisionAccess.shopManage) ||
      _divisions.contains(DivisionAccess.userManagement) ||
      _divisions.contains(DivisionAccess.manager);
  bool get _canAccessMonitor =>
      _divisions.contains(DivisionAccess.monitorManage) ||
      _divisions.contains(DivisionAccess.itSupport) ||
      _divisions.contains(DivisionAccess.itTelemetryDelete);
  bool get _canManageUsers =>
      _divisions.contains(DivisionAccess.owner) ||
      _divisions.contains(DivisionAccess.manager) ||
      _divisions.contains(DivisionAccess.superAdmin);
  String get _actorLabel {
    if (_divisions.isEmpty) return 'Viewer';
    final sorted = _divisions.toList()..sort();
    return 'Divisi: ${sorted.join(', ')}';
  }

  bool _isLoading = true;
  bool _isBusy = false;
  String? _errorMessage;
  String _resolvedUid = '';

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    _resolvedUid = (widget.targetUid?.trim().isNotEmpty ?? false)
        ? widget.targetUid!.trim()
        : (user?.uid ?? '');

    _preferences = SettingPreferencesData(
      companyPath: widget.companyPath,
      userEmail: user?.email,
      roleLabel: _actorLabel,
    );

    _unifiedService.setCurrentRoute('/settings');
    unawaited(
      _unifiedService
          .logScreenView(
            appKey: widget.appSource.key,
            appLabel: widget.appSource.label,
            screenName: 'setting_screen',
            screenClass: 'SettingScreen',
          )
          .then(
            (_) => _unifiedService.recordLog(
              app: widget.appSource,
              level: TelemetryLogLevel.info,
              message:
                  'Membuka SettingScreen (uid: ${_resolvedUid.isEmpty ? '-' : _resolvedUid})',
            ),
          )
          .catchError((_) {}),
    );

    unawaited(_loadSettings());
  }

  void _recordError(
    Object error,
    StackTrace stackTrace,
    String reason, {
    String eventName = 'settings_error',
  }) {
    unawaited(
      _unifiedService
          .recordLog(
            app: widget.appSource,
            level: TelemetryLogLevel.error,
            message: '$reason: $error',
            error: error,
            stackTrace: stackTrace,
          )
          .then(
            (_) => _unifiedService.recordCrash(
              app: widget.appSource,
              error: error,
              stackTrace: stackTrace,
              reason: reason,
              fatal: false,
              extra: <String, dynamic>{
                'screen': 'setting_screen',
                'target_uid': _resolvedUid,
                'actor_label': _actorLabel,
              },
            ),
          )
          .then(
            (_) => _unifiedService.logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: eventName,
              params: <String, Object?>{
                'target_uid': _resolvedUid,
                'actor_label': _actorLabel,
                'error': error.toString(),
              },
            ),
          )
          .catchError((_) {}),
    );
  }

  ThemeMode _parseThemeMode(String? raw) {
    switch ((raw ?? '').trim().toLowerCase()) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final user = FirebaseAuth.instance.currentUser;
    final uid = _resolvedUid.isNotEmpty ? _resolvedUid : (user?.uid ?? '');

    try {
      final divisions = uid.isNotEmpty
          ? await getUserDivisions(uid: uid)
          : const <int>{};
      final sorted = divisions.toList()..sort();
      final label = sorted.isEmpty ? 'Viewer' : 'Divisi: ${sorted.join(', ')}';

      final savedMap = uid.isNotEmpty
          ? await rtdbService.getMap('matrix/settings/$uid')
          : null;

      final loaded = SettingPreferencesData(
        themeMode: _parseThemeMode(savedMap?['themeMode']?.toString()),
        notificationsEnabled: savedMap?['notificationsEnabled'] != false,
        crashTelemetryEnabled: savedMap?['crashTelemetryEnabled'] != false,
        autoSyncRtdb: savedMap?['autoSyncRtdb'] != false,
        companyPath:
            (savedMap?['companyPath']?.toString().trim().isNotEmpty ?? false)
            ? savedMap!['companyPath'].toString().trim()
            : widget.companyPath,
        roleLabel: label,
        userEmail: user?.email,
      );

      if (!mounted) return;
      setState(() {
        _divisions = divisions;
        _preferences = loaded;
        _isLoading = false;
      });

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'settings_loaded',
              params: <String, Object?>{
                'uid': uid,
                'divisions': sorted.join(','),
                'theme_mode': loaded.themeMode.name,
              },
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal memuat pengaturan di SettingScreen',
        eventName: 'settings_load_failed',
      );
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat pengaturan: $e';
      });
    }
  }

  Future<void> _persistPreferences(
    SettingPreferencesData next, {
    required String settingKey,
    required Object? newValue,
    String actionSummary = 'Perbarui pengaturan',
  }) async {
    final prev = _preferences;
    setState(() {
      _isBusy = true;
      _errorMessage = null;
      _preferences = next;
    });

    try {
      if (_resolvedUid.isNotEmpty) {
        await rtdbService
            .updateData('matrix/settings/$_resolvedUid', <String, Object?>{
              'themeMode': next.themeMode.name,
              'notificationsEnabled': next.notificationsEnabled,
              'crashTelemetryEnabled': next.crashTelemetryEnabled,
              'autoSyncRtdb': next.autoSyncRtdb,
              'companyPath': next.companyPath,
              'updatedAt': DateTime.now().toIso8601String(),
            });
      }

      if (!mounted) return;
      setState(() => _isBusy = false);

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'settings_updated',
              params: <String, Object?>{
                'uid': _resolvedUid,
                'setting_key': settingKey,
                'value': newValue?.toString() ?? '',
                'divisions': _actorLabel,
              },
            )
            .then(
              (_) => _unifiedService.logEdit(
                app: widget.appSource,
                entity: 'matrix_settings',
                targetId: _resolvedUid.isEmpty ? 'local' : _resolvedUid,
                summary: '$actionSummary ($settingKey)',
                changes: <String, dynamic>{
                  settingKey: newValue,
                  'themeMode': next.themeMode.name,
                  'notificationsEnabled': next.notificationsEnabled,
                  'crashTelemetryEnabled': next.crashTelemetryEnabled,
                  'autoSyncRtdb': next.autoSyncRtdb,
                },
              ),
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message:
                    '$actionSummary: $settingKey -> ${newValue ?? '-'} (uid: $_resolvedUid)',
              ),
            )
            .catchError((_) {}),
      );
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal menyimpan pengaturan $settingKey',
        eventName: 'settings_save_failed',
      );
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _preferences = prev;
        _errorMessage = 'Gagal menyimpan pengaturan: $e';
      });
      _showSnackBar('Gagal menyimpan pengaturan: $e', isError: true);
    }
  }

  Future<void> _resetDefaults() async {
    const defaults = SettingPreferencesData();
    final next = defaults.copyWith(
      companyPath: widget.companyPath,
      roleLabel: _actorLabel,
      userEmail: _preferences.userEmail,
    );

    widget.onThemeModeChanged?.call(next.themeMode);
    await _persistPreferences(
      next,
      settingKey: 'reset_defaults',
      newValue: 'system',
      actionSummary: 'Kembalikan pengaturan default',
    );
    _showSnackBar('Pengaturan dikembalikan ke default.');
  }

  Future<void> _exportTelemetry() async {
    if (!_canExportTelemetry) return;
    setState(() => _isBusy = true);

    try {
      final logs = await _unifiedService
          .watchLogs(filterApp: widget.appSource, limit: 30)
          .first;
      final payload = <String, dynamic>{
        'screen': 'setting_screen',
        'appKey': widget.appSource.key,
        'uid': _resolvedUid,
        'divisions': _actorLabel,
        'preferences': <String, dynamic>{
          'themeMode': _preferences.themeMode.name,
          'notificationsEnabled': _preferences.notificationsEnabled,
          'crashTelemetryEnabled': _preferences.crashTelemetryEnabled,
          'autoSyncRtdb': _preferences.autoSyncRtdb,
          'companyPath': _preferences.companyPath,
        },
        'logs': logs.map((e) => e.toMap()).toList(),
      };

      final savedPath = await downloadTelemetryFile(
        fileName: 'settings_telemetry.json',
        content: const JsonEncoder.withIndent('  ').convert(payload),
      );

      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'settings_telemetry_exported',
              params: <String, Object?>{'uid': _resolvedUid},
            )
            .catchError((_) {}),
      );

      _showSnackBar('Telemetri disimpan: $savedPath');
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal ekspor telemetri di SettingScreen',
        eventName: 'settings_telemetry_export_failed',
      );
      _showSnackBar('Gagal mengunduh telemetri: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _handleLogout() async {
    setState(() => _isBusy = true);
    try {
      unawaited(
        _unifiedService
            .logEvent(
              appKey: widget.appSource.key,
              appLabel: widget.appSource.label,
              eventName: 'logout_requested',
              params: <String, Object?>{
                'uid': _resolvedUid,
                'source': 'setting_screen',
              },
            )
            .then(
              (_) => _unifiedService.recordLog(
                app: widget.appSource,
                level: TelemetryLogLevel.info,
                message: 'Logout dari SettingScreen (uid: $_resolvedUid)',
              ),
            )
            .catchError((_) {}),
      );

      if (widget.onLogout != null) {
        widget.onLogout!();
      } else {
        await FirebaseAuth.instance.signOut();
      }
    } catch (e, st) {
      _recordError(
        e,
        st,
        'Gagal logout di SettingScreen',
        eventName: 'logout_failed',
      );
      if (mounted) {
        setState(() => _isBusy = false);
        _showSnackBar('Gagal keluar dari sesi: $e', isError: true);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    showCenterSnackBar(context, message, isError: isError);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: SettingAppBar(
        title: 'Pengaturan',
        subtitle: _actorLabel,
        isBusy: _isBusy,
        canExportTelemetry: _canExportTelemetry,
        onRefresh: () => unawaited(_loadSettings()),
        onExportTelemetry: () => unawaited(_exportTelemetry()),
        onResetDefaults: () => unawaited(_resetDefaults()),
      ),
      body: SettingBody(
        preferences: _preferences,
        isLoading: _isLoading,
        isBusy: _isBusy,
        canManageUsers: _canManageUsers,
        canEditCompany: _canEditCompany,
        canAccessMonitor: _canAccessMonitor,
        errorMessage: _errorMessage,
        onRefresh: _loadSettings,
        onThemeModeChanged: (mode) {
          widget.onThemeModeChanged?.call(mode);
          unawaited(
            _persistPreferences(
              _preferences.copyWith(themeMode: mode),
              settingKey: 'themeMode',
              newValue: mode.name,
              actionSummary: 'Ubah tema aplikasi',
            ),
          );
        },
        onNotificationsChanged: (enabled) => unawaited(
          _persistPreferences(
            _preferences.copyWith(notificationsEnabled: enabled),
            settingKey: 'notificationsEnabled',
            newValue: enabled,
            actionSummary: 'Ubah notifikasi internal',
          ),
        ),
        onCrashTelemetryChanged: (enabled) => unawaited(
          _persistPreferences(
            _preferences.copyWith(crashTelemetryEnabled: enabled),
            settingKey: 'crashTelemetryEnabled',
            newValue: enabled,
            actionSummary: 'Ubah telemetri & crash log',
          ),
        ),
        onAutoSyncChanged: (enabled) => unawaited(
          _persistPreferences(
            _preferences.copyWith(autoSyncRtdb: enabled),
            settingKey: 'autoSyncRtdb',
            newValue: enabled,
            actionSummary: 'Ubah sinkronisasi RTDB otomatis',
          ),
        ),
        onOpenCompanyProfile: () =>
            unawaited(AppNavigation.pushToCompanyProfile<void>(context)),
        onOpenManagement: () => AppNavigation.pushToManagementUser(context),
        onOpenMonitor: () => unawaited(
          AppNavigation.pushToMonitor<void>(
            context,
            targetUid: _resolvedUid.isEmpty ? null : _resolvedUid,
          ),
        ),
        onOpenHelpCenter: () => AppNavigation.openHelpCenter(context),
        onLogout: () => unawaited(_handleLogout()),
      ),
    );
  }
}
