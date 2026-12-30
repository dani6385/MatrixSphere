import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan lokal riwayat pencarian berbasis [SharedPreferences].
class SearchHistoryService {
  const SearchHistoryService._();

  static const String defaultKey = 'shop_sphere_search_history_v1';
  static const int maxItems = 15;

  static Future<List<String>> load({String key = defaultKey}) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(key) ?? const <String>[];
    return raw
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  static Future<List<String>> add(
    String query, {
    String key = defaultKey,
    int limit = maxItems,
  }) async {
    final clean = query.trim();
    if (clean.isEmpty) return load(key: key);

    final prefs = await SharedPreferences.getInstance();
    final current = (prefs.getStringList(key) ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e.toLowerCase() != clean.toLowerCase())
        .toList();

    current.insert(0, clean);
    final trimmed = current.length > limit
        ? current.sublist(0, limit)
        : current;
    await prefs.setStringList(key, trimmed);
    return trimmed;
  }

  static Future<List<String>> remove(
    String query, {
    String key = defaultKey,
  }) async {
    final clean = query.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final next = (prefs.getStringList(key) ?? const <String>[])
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e.toLowerCase() != clean)
        .toList();
    await prefs.setStringList(key, next);
    return next;
  }

  static Future<void> clear({String key = defaultKey}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key);
  }
}
