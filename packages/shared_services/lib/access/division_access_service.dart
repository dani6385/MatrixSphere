import 'package:shared_services/shared_services.dart';
import 'division_permissions.dart';

class DivisionAccessService {
  DivisionAccessService({RtdbService? db}) : _db = db ?? rtdbService;

  final RtdbService _db;

  Future<DivisionAccessProfile> resolveForUid(
    String uid, {
    List<String> divisionsToCheck = const [
      MatrixDivisions.applicationTroubleshoot,
      MatrixDivisions.investigasi,
      MatrixDivisions.it,
    ],
  }) async {
    final cleanUid = uid.trim();
    if (cleanUid.isEmpty) {
      return const DivisionAccessProfile(uid: '');
    }

    final foundDivisions = <String>{};
    final mergedPermissions = <String, bool>{};
    var anyActive = false;

    for (final scope in const ['matrix', 'seller']) {
      for (final div in divisionsToCheck) {
        final path =
            scope == 'matrix' ? 'matrix/divisions/$div' : '$scope/$div';
        final map = await _db.getMap(path);
        if (map == null || map.isEmpty) continue;

        final entry = _findUserEntry(map, cleanUid);
        if (entry != null && entry['active'] == true) {
          anyActive = true;
          foundDivisions.add(div.toLowerCase());

          final rawPerms = entry['permissions'];
          if (rawPerms is Map) {
            rawPerms.forEach((k, v) {
              if (v == true) {
                mergedPermissions[k.toString()] = true;
              }
            });
          }
        }
      }
    }

    return DivisionAccessProfile(
      uid: cleanUid,
      divisions: foundDivisions,
      permissions: mergedPermissions,
      isActive: anyActive,
    );
  }

  Map<String, dynamic>? _findUserEntry(Map<String, dynamic> map, String uid) {
    final direct = map[uid];
    if (direct is Map) {
      return Map<String, dynamic>.from(direct);
    }
    for (final val in map.values) {
      if (val is Map && val['uid']?.toString().trim() == uid) {
        return Map<String, dynamic>.from(val);
      }
    }
    return null;
  }
}
