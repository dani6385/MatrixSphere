// lib/utils/map_reader_utils.dart
import 'package:firebase_database/firebase_database.dart';

class MapReaderUtils {
  static String readString(
    Map<dynamic, dynamic> map,
    String key,
    String fallback,
  ) {
    final String? val = map[key]?.toString().trim();
    return (val != null && val.isNotEmpty) ? val : fallback;
  }

  static int readInt(
    Map<dynamic, dynamic> map,
    String key, {
    int fallback = 0,
  }) {
    final Object? raw = map[key];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw != null) {
      return int.tryParse(raw.toString().trim()) ?? fallback;
    }
    return fallback;
  }

  static Map<dynamic, dynamic> extractMap(DatabaseEvent event) {
    final Object? rawValue = event.snapshot.value;
    if (rawValue is Map) return rawValue;
    return <dynamic, dynamic>{};
  }

  static Map<String, dynamic> extractSubMap(
    Map<dynamic, dynamic> parentMap,
    String key,
  ) {
    final Object? rawChild = parentMap[key];
    if (rawChild is Map) {
      return rawChild.map(
        (dynamic k, dynamic v) => MapEntry<String, dynamic>(k.toString(), v),
      );
    }
    return <String, dynamic>{};
  }
}
