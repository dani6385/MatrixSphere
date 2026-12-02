import 'package:firebase_database/firebase_database.dart';
import 'package:logger/logger.dart';

class SystemRtdbService {
  final FirebaseDatabase _database;
  final Logger _logger = Logger();

  SystemRtdbService({FirebaseDatabase? database})
    : _database = database ?? FirebaseDatabase.instance;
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
}
