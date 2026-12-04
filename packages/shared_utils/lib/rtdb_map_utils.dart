// lib/utils/rtdb_map_utils.dart
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class RtdbMapUtils {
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

  static Map<dynamic, dynamic> extractMapFromEvent(DatabaseEvent event) {
    final Object? rawValue = event.snapshot.value;
    if (rawValue is Map) return rawValue;
    return <dynamic, dynamic>{};
  }

  static Map<dynamic, dynamic> extractMapFromSnapshot(
    AsyncSnapshot<DatabaseEvent> snapshot,
  ) {
    final Object? rawValue = snapshot.data?.snapshot.value;
    if (rawValue is Map) return rawValue;
    return <dynamic, dynamic>{};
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

  static double? parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString().trim());
  }

  static int parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString().trim()) ?? fallback;
  }

  static bool parseBool(dynamic value, {bool fallback = false}) {
    if (value == null) return fallback;
    if (value is bool) return value;
    if (value is String) {
      final String lower = value.trim().toLowerCase();
      if (lower == 'true') return true;
      if (lower == 'false') return false;
    }
    return fallback;
  }

  static String formatPhotoType(String? rawType) {
    switch (rawType?.trim()) {
      case 'front_selfie':
        return 'Kamera Depan (Selfie)';
      case 'rear_site':
        return 'Kamera Belakang (Bukti Lokasi/Kerja)';
      case 'both':
        return 'Kamera Depan & Belakang';
      default:
        return 'Kamera Depan (Selfie)';
    }
  }
}
