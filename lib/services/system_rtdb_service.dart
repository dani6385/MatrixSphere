import 'dart:async';
import 'dart:async' as async;
import 'package:shared_services/shared_services.dart';
import 'package:logger/logger.dart';

class SystemRtdbService {
  final RtdbService _rtdb;
  final Logger _logger = Logger();

  SystemRtdbService({RtdbService? rtdb}) : _rtdb = rtdb ?? rtdbService;
  String? get currentUid => _rtdb.currentUid;

  /// Membaca node yang diizinkan saja secara paralel (TIDAK menyentuh root)
  Future<Map<String, dynamic>> fetchRootMap() async {
    try {
      final results = await Future.wait([
        _rtdb.ref('company_profile').once(),
        _rtdb.ref('members').once(),
        _rtdb.ref('system_overview').once(),
      ]);

      return {
        'company_profile': _castValue(results[0].snapshot.value),
        'members': _castValue(results[1].snapshot.value),
        'system_overview': _castValue(results[2].snapshot.value),
      };
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal mengambil data node dari RTDB',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Stream<Map<String, dynamic>> watchSystemSnapshot() {
    final uid = currentUid;
    if (uid == null) {
      return Stream.error(StateError('Pengguna belum login (auth == null).'));
    }

    final controller = StreamController<Map<String, dynamic>>.broadcast();
    final state = <String, dynamic>{
      'company_profile': <String, dynamic>{},
      'members': <String, dynamic>{},
      'current_matrix_member': <String, dynamic>{},
      'app_errors': <String, dynamic>{},
      'attendance_matrix': <String, dynamic>{},
      'system': <String, dynamic>{},
      'approval': <String, dynamic>{},
      'system_overview': <String, dynamic>{},
    };

    void emit() {
      if (!controller.isClosed) {
        controller.add(Map<String, dynamic>.from(state));
      }
    }

    async.unawaited(
      fetchSystemSnapshot()
          .then((initial) {
            state.addAll(initial);
            emit();
          })
          .catchError((Object e, StackTrace st) {
            _logger.e(
              'Initial read SystemRtdbService gagal',
              error: e,
              stackTrace: st,
            );
            if (!controller.isClosed) controller.addError(e, st);
          }),
    );

    const paths = <String, String>{
      'company_profile': 'company_profile',
      'members': 'members',
      'app_errors': 'app_errors',
      'attendance_matrix': 'attendance/matrix',
      'system': 'system',
      'approval': 'approval',
      'system_overview': 'system_overview',
    };

    final subs = <async.StreamSubscription?>[];

    final memberSub = _rtdb
        .watchMap('members/matrix_member/$uid')
        .listen(
          (data) {
            state['current_matrix_member'] = data ?? <String, dynamic>{};
            emit();
          },
          onError: (Object e, StackTrace st) {
            _logger.w(
              'Stream members/matrix_member/$uid error: $e',
              error: e,
              stackTrace: st,
            );
          },
        );
    subs.add(memberSub);

    paths.forEach((key, path) {
      final sub = _rtdb
          .watchMap(path)
          .listen(
            (data) {
              state[key] = data ?? <String, dynamic>{};
              emit();
            },
            onError: (Object error, StackTrace stackTrace) {
              _logger.w(
                'Stream "$path" gagal/ditolak: $error',
                error: error,
                stackTrace: stackTrace,
              );
              final optionalAdminPath = key == 'system' || key == 'approval';
              if (!optionalAdminPath && !controller.isClosed) {
                controller.addError(error, stackTrace);
              }
            },
          );
      subs.add(sub);
    });

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub?.cancel();
      }
    };

    return controller.stream;
  }

  Future<void> updateApprovalDecision({
    required String approvalId,
    required String status,
  }) async {
    final payload = <String, Object?>{
      'status': status,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
      'updatedBy': currentUid ?? 'system',
    };

    try {
      await _rtdb.updateData('approval/$approvalId', payload);
    } catch (_) {
      await _rtdb.updateData('system_overview/approvals/$approvalId', payload);
    }
  }

  Future<void> resolveViolation(String violationId) {
    return _rtdb.updateData('system_overview/violations/$violationId', {
      'isResolved': true,
      'resolvedAt': DateTime.now().millisecondsSinceEpoch,
      'resolvedBy': currentUid ?? 'system',
    });
  }

  /// Mendengarkan perubahan realtime pada node spesifik (TIDAK menyentuh root)
  Stream<Map<String, dynamic>> watchRootMap() {
    final controller = StreamController<Map<String, dynamic>>.broadcast();
    final cache = <String, dynamic>{
      'company_profile': <String, dynamic>{},
      'members': <String, dynamic>{},
      'system_overview': <String, dynamic>{},
    };

    void emitCurrent() {
      if (!controller.isClosed) {
        controller.add(Map<String, dynamic>.from(cache));
      }
    }

    final subProfile = _rtdb
        .ref('company_profile')
        .onValue
        .listen(
          (event) {
            cache['company_profile'] = _castValue(event.snapshot.value);
            emitCurrent();
          },
          onError: (Object e, StackTrace st) {
            _logger.e('Error stream company_profile', error: e, stackTrace: st);
            if (!controller.isClosed) controller.addError(e, st);
          },
        );

    final subMembers = _rtdb
        .ref('members')
        .onValue
        .listen(
          (event) {
            cache['members'] = _castValue(event.snapshot.value);
            emitCurrent();
          },
          onError: (Object e, StackTrace st) {
            _logger.e('Error stream members', error: e, stackTrace: st);
            if (!controller.isClosed) controller.addError(e, st);
          },
        );

    final subOverview = _rtdb
        .ref('system_overview')
        .onValue
        .listen(
          (event) {
            cache['system_overview'] = _castValue(event.snapshot.value);
            emitCurrent();
          },
          onError: (Object e, StackTrace st) {
            _logger.e('Error stream system_overview', error: e, stackTrace: st);
            if (!controller.isClosed) controller.addError(e, st);
          },
        );

    controller.onCancel = () async {
      await subProfile.cancel();
      await subMembers.cancel();
      await subOverview.cancel();
    };

    return controller.stream;
  }

  Future<void> updateNode(String path, Map<String, dynamic> data) async {
    try {
      await _rtdb.ref(path).update(data);
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal memperbarui path RTDB: $path',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchSystemSnapshot() async {
    final uid = currentUid;
    if (uid == null) {
      throw StateError('Pengguna belum login (auth == null).');
    }

    final entries = await Future.wait([
      _safeGet('company_profile'),
      _safeGet('members'),
      _safeGet('members/matrix_member/$uid'),
      _safeGet('app_errors'),
      _safeGet('attendance/matrix'),
      _safeGet('system'),
      _safeGet('approval'),
      _safeGet('system_overview'),
    ]);

    return {
      'company_profile': entries[0],
      'members': entries[1],
      'current_matrix_member': entries[2],
      'app_errors': entries[3],
      'attendance_matrix': entries[4],
      'system': entries[5],
      'approval': entries[6],
      'system_overview': entries[7],
    };
  }

  Map<String, dynamic> _deepMapCast(Map<dynamic, dynamic> source) {
    return source.map((key, value) {
      final stringKey = key.toString();
      if (value is Map) {
        return MapEntry(stringKey, _deepMapCast(value));
      }
      if (value is List) {
        return MapEntry(
          stringKey,
          value.map((e) => e is Map ? _deepMapCast(e) : e).toList(),
        );
      }
      return MapEntry(stringKey, value);
    });
  }

  dynamic _castValue(Object? value) {
    if (value is Map) {
      return _deepMapCast(value);
    }
    if (value is List) {
      return value
          .map((item) => item is Map ? _deepMapCast(item) : item)
          .toList();
    }
    return value;
  }

  Future<Map<String, dynamic>> _safeGet(String path) async {
    try {
      return await _rtdb.getMap(path) ?? <String, dynamic>{};
    } catch (e) {
      _logger.w('Lewati baca "$path": $e');
      return <String, dynamic>{};
    }
  }
}
