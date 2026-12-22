import 'package:flutter/material.dart';

enum SyncIntervalOption {
  realtime,
  seconds15,
  seconds30,
  minute1,
  minutes5,
}

@immutable
class SettingData {
  final ThemeMode themeMode;
  final bool useMaterial3;
  final bool pushNotifications;
  final bool criticalAlertsOnly;
  final bool soundEnabled;
  final SyncIntervalOption syncInterval;
  final bool wifiOnlySync;
  final bool crashReporting;
  final bool sessionLockEnabled;
  final String appVersion;
  final String environmentLabel;

  const SettingData({
    this.themeMode = ThemeMode.system,
    this.useMaterial3 = true,
    this.pushNotifications = true,
    this.criticalAlertsOnly = false,
    this.soundEnabled = true,
    this.syncInterval = SyncIntervalOption.realtime,
    this.wifiOnlySync = false,
    this.crashReporting = true,
    this.sessionLockEnabled = false,
    this.appVersion = '1.0.0',
    this.environmentLabel = 'Production (RTDB)',
  });

  SettingData copyWith({
    ThemeMode? themeMode,
    bool? useMaterial3,
    bool? pushNotifications,
    bool? criticalAlertsOnly,
    bool? soundEnabled,
    SyncIntervalOption? syncInterval,
    bool? wifiOnlySync,
    bool? crashReporting,
    bool? sessionLockEnabled,
    String? appVersion,
    String? environmentLabel,
  }) {
    return SettingData(
      themeMode: themeMode ?? this.themeMode,
      useMaterial3: useMaterial3 ?? this.useMaterial3,
      pushNotifications: pushNotifications ?? this.pushNotifications,
      criticalAlertsOnly: criticalAlertsOnly ?? this.criticalAlertsOnly,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      syncInterval: syncInterval ?? this.syncInterval,
      wifiOnlySync: wifiOnlySync ?? this.wifiOnlySync,
      crashReporting: crashReporting ?? this.crashReporting,
      sessionLockEnabled: sessionLockEnabled ?? this.sessionLockEnabled,
      appVersion: appVersion ?? this.appVersion,
      environmentLabel: environmentLabel ?? this.environmentLabel,
    );
  }
}
