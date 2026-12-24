// D:/matrixsphere/lib/navigations/matrix_division_access.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_services/shared_services.dart';

class DivisionAccess {
  static const int basic = 1;
  static const int attendance = 2;
  static const int chat = 3;
  static const int notifications = 4;
  static const int monitorView = 5;
  static const int shopView = 6;
  static const int complaintHandle = 7;
  static const int violationReview = 8;
  static const int approval = 9;
  static const int financeView = 10;
  static const int financeManage = 11;
  static const int hrView = 12;
  static const int userManagement = 13;
  static const int networkView = 14;
  static const int networkManage = 15;
  static const int itSupport = 16;
  static const int itTelemetryDelete = 17;
  static const int auditor = 18;
  static const int manager = 19;
  static const int superAdmin = 20;

  static const List<int> all = [
    basic,
    attendance,
    chat,
    notifications,
    monitorView,
    shopView,
    complaintHandle,
    violationReview,
    approval,
    financeView,
    financeManage,
    hrView,
    userManagement,
    networkView,
    networkManage,
    itSupport,
    itTelemetryDelete,
    auditor,
    manager,
    superAdmin,
  ];

  static const Map<int, String> labels = {
    1: 'Divisi 1 - Umum / Viewer Dasar, Monitoring (Lihat), Keuangan (Lihat), Manajemen User / HR (Lihat), Jaringan (Lihat)',
    2: 'Divisi 2 - Operasional / Absensi',
    3: 'Divisi 3 - Chat Internal',
    4: 'Divisi 4 - Notifikasi Sistem',
    5: 'Divisi 5 - Monitoring (Kelola & Filter)',
    6: 'Divisi 6 - Lihat Data Toko',
    7: 'Divisi 7 - Komplain & Tiket',
    8: 'Divisi 8 - Tinjau Pelanggaran',
    9: 'Divisi 9 - Approval Toko',
    10: 'Divisi 10 - Keuangan (Verifikasi & Rekonsiliasi)',
    11: 'Divisi 11 - Keuangan (Kelola)',
    12: 'Divisi 12 - HR (Absensi & Penugasan)',
    13: 'Divisi 13 - Manajemen User / HR',
    14: 'Divisi 14 - Jaringan (Kelola)',
    15: 'Divisi 15 - IT Support',
    16: 'Divisi 16 - IT & Hapus Telemetri',
    17: 'Divisi 17 - Auditor',
    18: 'Divisi 18 - Manager',
    19: 'Divisi 19 - Owner',
    20: 'Divisi 20 - Super Admin',
  };

  static String labelOf(int division) => labels[division] ?? 'Divisi $division';
}

/// Ambil daftar divisi aktif (1–20) milik user saat ini.
const int minRequiredDivisionsPerUid = 3;

/// Membaca daftar divisi (1–20) yang benar-benar dimiliki UID dari RTDB.
/// Tidak lagi otomatis mengisi 1..20 hanya karena `matrix_admin` atau `divisionLevel`.
Future<Set<int>> getUserDivisions({String? uid, RtdbService? db}) async {
  final targetUid = (uid ?? FirebaseAuth.instance.currentUser?.uid ?? '')
      .trim();
  if (targetUid.isEmpty) return const <int>{};

  final database = db ?? rtdbService;
  final access = await database.getMap('uid_access/$targetUid');
  if (access == null || access['matrixActive'] != true) return const <int>{};

  final result = <int>{};

  final rawList = access['divisions'];
  if (rawList is List) {
    for (final item in rawList) {
      final parsed = int.tryParse('$item');
      if (parsed != null && parsed >= 1 && parsed <= 20) {
        result.add(parsed);
      }
    }
  } else if (rawList is Map) {
    for (final entry in rawList.entries) {
      if (entry.value != true) continue;
      final parsed = int.tryParse(entry.key.toString());
      if (parsed != null && parsed >= 1 && parsed <= 20) {
        result.add(parsed);
      }
    }
  }

  return result;
}

/// Cek akses divisi dengan aturan:
/// 1. UID harus memiliki minimal 3 divisi unik.
/// 2. Divisi yang diminta harus ada di set divisi UID (termasuk jika meminta 19 atau 20).
Future<bool> hasDivisionAccess(
  int requiredDivision, {
  String? uid,
  RtdbService? db,
}) async {
  if (requiredDivision < 1 || requiredDivision > 20) return false;

  final divisions = await getUserDivisions(uid: uid, db: db);
  if (divisions.length < minRequiredDivisionsPerUid) {
    return false;
  }

  return divisions.contains(requiredDivision);
}
