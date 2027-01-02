class CrashFreeMetrics {
  final int totalSessions;
  final int crashedSessions;
  final double percentage;

  const CrashFreeMetrics({
    required this.totalSessions,
    required this.crashedSessions,
    required this.percentage,
  });

  String get formatted =>
      totalSessions <= 0 ? '-' : '${percentage.toStringAsFixed(1)}%';

  static CrashFreeMetrics fromCounts({
    required int totalSessions,
    required int crashedSessions,
  }) {
    if (totalSessions <= 0) {
      return const CrashFreeMetrics(
        totalSessions: 0,
        crashedSessions: 0,
        percentage: 100.0,
      );
    }

    final clampedCrashes = crashedSessions.clamp(0, totalSessions);
    final safeSessions = totalSessions - clampedCrashes;
    final pct = (safeSessions / totalSessions) * 100.0;

    return CrashFreeMetrics(
      totalSessions: totalSessions,
      crashedSessions: clampedCrashes,
      percentage: pct.clamp(0.0, 100.0),
    );
  }

  /// Fallback dari map RTDB telemetry (analytics + crashes).
  static CrashFreeMetrics fromTelemetryMaps({
    Map<dynamic, dynamic>? analyticsMap,
    Map<dynamic, dynamic>? crashesMap,
    int? sinceTimestampMs,
  }) {
    final sessionKeys = <String>{};
    int eventCount = 0;

    if (analyticsMap != null) {
      for (final entry in analyticsMap.entries) {
        final row = entry.value;
        if (row is! Map) continue;
        final ts = _toInt(row['timestamp']);
        if (sinceTimestampMs != null && ts != null && ts < sinceTimestampMs) {
          continue;
        }
        eventCount++;
        final sid = (row['sessionId'] ?? row['uid'] ?? entry.key)
            .toString()
            .trim();
        if (sid.isNotEmpty) sessionKeys.add(sid);
      }
    }

    int fatalCrashCount = 0;
    final crashSessionKeys = <String>{};

    if (crashesMap != null) {
      for (final entry in crashesMap.entries) {
        final row = entry.value;
        if (row is! Map) continue;
        final ts = _toInt(row['timestamp']);
        if (sinceTimestampMs != null && ts != null && ts < sinceTimestampMs) {
          continue;
        }
        final isFatal = row['fatal'] == true ||
            (row['level']?.toString().toLowerCase() == 'fatal');
        if (isFatal) {
          fatalCrashCount++;
          final sid = (row['sessionId'] ?? row['uid'] ?? entry.key)
              .toString()
              .trim();
          if (sid.isNotEmpty) crashSessionKeys.add(sid);
        }
      }
    }

    // Jika tidak ada sessionId eksplisit, pakai jumlah event analytics sebagai basis.
    final totalBasis = sessionKeys.isNotEmpty ? sessionKeys.length : eventCount;
    final crashedBasis = crashSessionKeys.isNotEmpty
        ? crashSessionKeys.length
        : fatalCrashCount;

    return fromCounts(
      totalSessions: totalBasis,
      crashedSessions: crashedBasis,
    );
  }

  static int? _toInt(Object? v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse(v?.toString() ?? '');
  }
}
