import 'dart:async';

import 'package:camera/camera.dart';

/// Mengelola generasi inisialisasi, status dispose, antrean operasi,
/// dan pelepasan CameraController yang aman dari race condition CameraX.
class AttendanceCameraGuard {
  int _generation = 0;
  bool _isDisposed = false;
  Future<void> _queue = Future<void>.value();

  bool get isDisposed => _isDisposed;
  int get currentGeneration => _generation;

  int nextGeneration() => ++_generation;

  bool isCurrentGeneration(int generation) =>
      !_isDisposed && generation == _generation;

  void markDisposing() {
    _isDisposed = true;
    _generation++;
  }

  Future<T> enqueue<T>(Future<T> Function() operation) {
    final completer = Completer<T>();

    _queue = _queue
        .then((_) async {
          try {
            final result = await operation();
            if (!completer.isCompleted) {
              completer.complete(result);
            }
          } catch (error, stackTrace) {
            if (!completer.isCompleted) {
              completer.completeError(error, stackTrace);
            }
          }
        })
        .catchError((_) {});

    return completer.future;
  }

  Future<void> disposeSafely(CameraController? controller) async {
    if (controller == null) return;
    try {
      if (!controller.value.isInitialized) {
        await Future<void>.delayed(const Duration(milliseconds: 120));
      }
      await controller.dispose();
    } catch (_) {
      // Abaikan IllegalStateException saat surface CameraX belum siap/sudah dilepas.
    }
  }

  Future<void> enqueueDispose(CameraController? controller) {
    if (controller == null) return Future<void>.value();
    return enqueue(() => disposeSafely(controller));
  }
}
