// D:/matrixsphere/apps/seller_sphere/lib/navigations/division_access.dart
import 'package:shared_services/shared_services.dart';

export 'package:shared_services/auth/division_access_core.dart'
    show
        DivisionAccessService,
        DivisionScope,
        canActorAssignDivision,
        normalizeDivisionsWithBasic,
        parseDivisionIds,
        resolveSellerDivisionsFromMaps,
        sellerManagerAllowedDivisions;

/// Daftar ID divisi (1–20) khusus ekosistem **Seller Sphere**, menggunakan
/// engine bersama [DivisionAccessService] dengan scope [DivisionScope.seller].
class SellerDivisionAccess {
  static const int basic = 1;
  static const int attendance = 2;
  static const int chat = 3;
  static const int notifications = 4;
  static const int productView = 5;
  static const int productManage = 6;
  static const int orderView = 7;
  static const int orderHandle = 8;
  static const int posTransaction = 9;
  static const int financeView = 10;
  static const int financeManage = 11;
  static const int streaming = 12;
  static const int staffManage = 13;
  static const int voucherManage = 14;
  static const int customerManage = 15;
  static const int chatMonitor = 16;
  static const int auditor = 17;
  static const int manager = 18;
  static const int owner = 19;
  static const int superAdmin = 20;

  static const List<int> all = <int>[
    basic,
    attendance,
    chat,
    notifications,
    productView,
    productManage,
    orderView,
    orderHandle,
    posTransaction,
    financeView,
    financeManage,
    streaming,
    staffManage,
    voucherManage,
    customerManage,
    chatMonitor,
    auditor,
    manager,
    owner,
    superAdmin,
  ];

  /// Set default operasional untuk pekerja toko yang terdaftar pada
  /// `sellerShops/$shopId` sebelum pembagian divisi kustom dikonfigurasi.
  static const Set<int> defaultWorkerDivisions = <int>{
    basic,
    attendance,
    chat,
    notifications,
    productView,
    orderView,
    orderHandle,
    posTransaction,
    customerManage,
  };

  static const Map<int, String> labels = <int, String>{
    1: 'Divisi 1 - Umum / Lihat Beranda Toko',
    2: 'Divisi 2 - Operasional / Absensi Pekerja',
    3: 'Divisi 3 - Chat Pembeli & Order',
    4: 'Divisi 4 - Notifikasi Toko',
    5: 'Divisi 5 - Lihat Katalog & Stok Produk',
    6: 'Divisi 6 - Kelola Produk, Harga & Stok',
    7: 'Divisi 7 - Lihat Daftar Order',
    8: 'Divisi 8 - Ambil & Proses Order Pembeli',
    9: 'Divisi 9 - Kasir / Transaksi Langsung & Scan QR',
    10: 'Divisi 10 - Lihat Keuangan & Laporan',
    11: 'Divisi 11 - Kelola Keuangan & Pengeluaran',
    12: 'Divisi 12 - Live Streaming & Promosi',
    13: 'Divisi 13 - Manajemen Pekerja & Divisi Toko',
    14: 'Divisi 14 - Kelola Voucher & Akun Penjualan',
    15: 'Divisi 15 - Kelola Kontak & Pelanggan',
    16: 'Divisi 16 - Pantau Chat Pekerja ↔ Pembeli',
    17: 'Divisi 17 - Auditor Toko (Ditunjuk Super Admin)',
    18: 'Divisi 18 - Manager Toko (Khusus Kelola Pekerja & Keuangan)',
    19: 'Divisi 19 - Owner Toko (Pemilik & Hak Voting Super Admin)',
    20: 'Divisi 20 - Super Admin (Hanya Mengatur Akses Owner, Manager & Auditor; Jabatan 1 Tahun)',
  };

  static String labelOf(int division) => labels[division] ?? 'Divisi $division';
}

/// Minimal divisi unik untuk pekerja biasa saat divisi kustom aktif.
const int minRequiredSellerDivisionsPerUid = defaultMinRequiredDivisionsPerUid;

/// Membaca daftar divisi aktif (1–20) milik UID di Seller Sphere dari RTDB.
Future<Set<int>> getSellerUserDivisions({
  String? uid,
  String? shopId,
  RtdbService? db,
}) {
  return DivisionAccessService.getDivisions(
    scope: DivisionScope.seller,
    uid: uid,
    shopId: shopId,
    db: db,
  );
}

/// Cek apakah UID memiliki akses ke [requiredDivision] di Seller Sphere.
Future<bool> hasSellerDivisionAccess(
  int requiredDivision, {
  String? uid,
  String? shopId,
  RtdbService? db,
}) {
  return DivisionAccessService.hasAccess(
    scope: DivisionScope.seller,
    requiredDivision: requiredDivision,
    uid: uid,
    shopId: shopId,
    minRequired: minRequiredSellerDivisionsPerUid,
    db: db,
  );
}
