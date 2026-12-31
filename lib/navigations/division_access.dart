// D:/matrixsphere/lib/navigations/division_access.dart
import 'package:shared_services/shared_services.dart';

export 'package:shared_services/auth/division_access_core.dart'
    show
        DivisionAccessService,
        DivisionScope,
        buildSuperAdminTermRecord,
        canActorAssignDivision,
        isSuperAdminTermActive,
        matrixManagerAllowedDivisions,
        normalizeDivisionsWithBasic,
        parseDivisionIds,
        superAdminAssignableDivisions,
        superAdminTermDuration,
        tallySuperAdminVotes;

typedef MatrixDivisionAccess = DivisionAccess;

class DivisionAccess {
  // Divisi 1: semua akses LIHAT (read-only) + BALAS CHAT
  static const int basic = 1;

  // Divisi 2–20: khusus TINDAKAN (aksi / kelola / ubah / hapus / approve)
  static const int attendanceAction = 2;
  static const int chatAction = 3; // opsional: kelola/moderasi/hapus chat
  static const int notificationsAction = 4;
  static const int monitorManage = 5;
  static const int shopManage = 6;
  static const int complaintHandle = 7;
  static const int violationReview = 8;
  static const int approval = 9;
  static const int financeVerify = 10;
  static const int financeManage = 11;
  static const int hrAction = 12;
  static const int userManagement = 13;
  static const int networkManage = 14;
  static const int itSupport = 15;
  static const int itTelemetryDelete = 16;
  static const int auditor = 17;
  static const int manager = 18;
  static const int owner = 19;
  static const int superAdmin = 20;

  static const List<int> all = [
    basic,
    attendanceAction,
    chatAction,
    notificationsAction,
    monitorManage,
    shopManage,
    complaintHandle,
    violationReview,
    approval,
    financeVerify,
    financeManage,
    hrAction,
    userManagement,
    networkManage,
    itSupport,
    itTelemetryDelete,
    auditor,
    manager,
    owner,
    superAdmin,
  ];

  static const Map<int, String> labels = {
    1: 'Divisi 1 - Umum (Lihat Semua Data: Monitoring, Toko, Keuangan, HR/User, Jaringan, Notifikasi) & Balas Chat',
    2: 'Divisi 2 - Tindakan Operasional / Absensi (Catat, Edit, Validasi)',
    3: 'Divisi 3 - Tindakan Chat Internal (Moderasi, Tutup, Hapus)',
    4: 'Divisi 4 - Tindakan Notifikasi Sistem (Kirim & Broadcast)',
    5: 'Divisi 5 - Tindakan Monitoring (Kelola & Filter)',
    6: 'Divisi 6 - Tindakan Data Toko (Edit & Kelola)',
    7: 'Divisi 7 - Tindakan Komplain & Tiket (Proses & Selesaikan)',
    8: 'Divisi 8 - Tindakan Pelanggaran (Tinjau & Beri Sanksi)',
    9: 'Divisi 9 - Tindakan Approval Toko (Setujui / Tolak)',
    10: 'Divisi 10 - Tindakan Keuangan (Verifikasi & Rekonsiliasi)',
    11: 'Divisi 11 - Tindakan Keuangan (Input, Edit, Cairkan)',
    12: 'Divisi 12 - Tindakan HR (Atur Absensi & Penugasan)',
    13: 'Divisi 13 - Tindakan Manajemen User / HR (Tambah, Edit, Nonaktifkan)',
    14: 'Divisi 14 - Tindakan Jaringan (Konfigurasi & Kelola)',
    15: 'Divisi 15 - Tindakan IT Support (Perbaikan & Konfigurasi)',
    16: 'Divisi 16 - Tindakan IT & Hapus Telemetri',
    17: 'Divisi 17 - Auditor (Ekspor & Audit Tindakan — Ditunjuk Super Admin)',
    18: 'Divisi 18 - Manager (Khusus Kelola Pekerja & Keuangan — Ditunjuk Super Admin)',
    19: 'Divisi 19 - Owner (Hak Voting Super Admin — Ditunjuk Super Admin)',
    20: 'Divisi 20 - Super Admin (Hanya Mengatur Akses Owner, Manager & Auditor; Jabatan 1 Tahun Hasil Voting Owner)',
  };

  static String labelOf(int division) => labels[division] ?? 'Divisi $division';
}

/// Minimal divisi aktif (1–20) milik user Matrix.
const int minRequiredDivisionsPerUid = defaultMinRequiredDivisionsPerUid;

/// Membaca daftar divisi (1–20) Matrix milik UID dari RTDB (`matrixActive == true`).
Future<Set<int>> getUserDivisions({String? uid, RtdbService? db}) {
  return DivisionAccessService.getDivisions(
    scope: DivisionScope.matrix,
    uid: uid,
    db: db,
  );
}

/// Cek akses divisi Matrix dengan aturan:
/// 1. Semua divisi 2–20 otomatis disertai Divisi 1 (baca umum & balas chat).
/// 2. Tidak ada bypass akses penuh untuk Manager (18), Owner (19), atau Super Admin (20).
/// 3. Divisi Super Admin (20) hanya aktif selama masa jabatan 1 tahun hasil voting Owner.
Future<bool> hasDivisionAccess(
  int requiredDivision, {
  String? uid,
  RtdbService? db,
}) {
  return DivisionAccessService.hasAccess(
    scope: DivisionScope.matrix,
    requiredDivision: requiredDivision,
    uid: uid,
    minRequired: minRequiredDivisionsPerUid,
    db: db,
  );
}
