// D:/matrixsphere/packages/shared_core/lib/core/sync_controller.dart
import 'package:flutter/foundation.dart';

typedef SyncAction = Future<void> Function();

class SyncController extends ChangeNotifier {
  bool _isSyncing = false;
  Object? _lastError;

  bool get isSyncing => _isSyncing;
  Object? get lastError => _lastError;

  Future<void> run(SyncAction action) async {
    if (_isSyncing) return;

    _isSyncing = true;
    _lastError = null;
    notifyListeners();

    try {
      await action();
    } catch (error) {
      _lastError = error;
      rethrow;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
