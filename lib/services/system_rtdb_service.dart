import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:logger/logger.dart';

class SystemRtdbService {
  final FirebaseDatabase _database;
  final Logger _logger = Logger();

  SystemRtdbService({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;

  /// Membaca node yang diizinkan saja secara paralel (TIDAK menyentuh root)
  Future<Map<String, dynamic>> fetchRootMap() async {
    try {
      final results = await Future.wait([
        _database.ref('company_profile').once(),
        _database.ref('members').once(),
        _database.ref('system_overview').once(),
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

    final subProfile = _database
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

    final subMembers = _database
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

    final subOverview = _database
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
      await _database.ref(path).update(data);
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal memperbarui path RTDB: $path',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Stream<Map<String, dynamic>> watchRootSystemData() {
    return _database
        .ref()
        .onValue
        .map((event) {
          final raw = event.snapshot.value;
          if (raw is Map) {
            return _deepMapCast(raw);
          }
          return <String, dynamic>{};
        })
        .handleError((Object error, StackTrace stackTrace) {
          _logger.e(
            'Error pada stream onValue root RTDB',
            error: error,
            stackTrace: stackTrace,
          );
        });
  }

  Future<Map<String, dynamic>> fetchRootSystemData() async {
    try {
      final event = await _database.ref().once();
      final raw = event.snapshot.value;
      if (raw is Map) {
        return _deepMapCast(raw);
      }
      return <String, dynamic>{};
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal mengambil snapshot root RTDB',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchSystemSnapshot() async {
    try {
      final event = await _database.ref('system_overview').once();
      final raw = event.snapshot.value;
      if (raw is Map) {
        return _deepMapCast(raw);
      }
      return <String, dynamic>{};
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal mengambil snapshot system_overview dari RTDB',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> updateApprovalStatus(String approvalId, String status) async {
    try {
      await _database.ref('system_overview/approvals/$approvalId').update({
        'status': status,
        'updatedAt': ServerValue.timestamp,
      });
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal memperbarui status approval $approvalId',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> markViolationResolved(String violationId) async {
    try {
      await _database.ref('system_overview/violations/$violationId').update({
        'isResolved': true,
        'resolvedAt': ServerValue.timestamp,
      });
    } catch (e, stackTrace) {
      _logger.e(
        'Gagal menandai pelanggaran $violationId selesai',
        error: e,
        stackTrace: stackTrace,
      );
      rethrow;
    }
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
}
