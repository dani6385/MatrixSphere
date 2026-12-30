import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/firebase/device_info_helper.dart';
import 'package:shared_services/services/unified_services.dart';

class DeviceTracker {
  DeviceTracker._();

  static final DeviceTracker instance = DeviceTracker._();

  StreamSubscription<User?>? _authSub;

  Future<void> attachPreLoginDeviceContext({
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    final device = await DeviceInfoHelper.getDeviceInfo();

    await UnifiedService.instance.setCustomKey('auth_state', 'guest');
    await UnifiedService.instance.setCustomKey('app_key', app.key);

    for (final entry in device.entries) {
      await UnifiedService.instance.setCustomKey(
        'device_${entry.key}',
        entry.value.toString(),
      );
    }
  }

  /// Panggil saat authStateChanges mengeluarkan User untuk menautkan UID ke telemetri.
  Future<void> linkUserOnLogin(
    User user, {
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    await UnifiedService.instance.bindUser(user.uid, app: app);
    await UnifiedService.instance.setCustomKey('auth_state', 'authenticated');
  }

  Future<StreamSubscription<User?>> startListening({
    MatrixAppSource app = MatrixAppSource.shopSphere,
  }) async {
    await _authSub?.cancel();

    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      await attachPreLoginDeviceContext(app: app);
    } else {
      await linkUserOnLogin(currentUser, app: app);
    }

    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null) {
        unawaited(attachPreLoginDeviceContext(app: app));
      } else {
        unawaited(linkUserOnLogin(user, app: app));
      }
    });

    return _authSub!;
  }

  Future<void> dispose() async {
    await _authSub?.cancel();
    _authSub = null;
  }
}
