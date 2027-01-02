/// Pusat definisi seluruh alamat rute (URL path) aplikasi Matrix Sphere
/// dan modul-modul di dalam monorepo.
class AppRoutes {
  // Mencegah instansiasi kelas karena seluruh properti bersifat static const
  AppRoutes._();

  // ===========================================================================
  // 1. AUTHENTICATION & ONBOARDING
  // ===========================================================================
  static const String login = '/login';
  static const String loginOption = '/login-option';
  static const String guestUser = '/guest-user';
  static const String userRegistration = '/user-registration';
  static const String forgotPassword = '/forgot-password';
  static const String shopRegistration = '/shop-registration';
  static const String verifyEmail = '/verify-email';
  static const String splash = '/splash';
  // ===========================================================================
  // 2. SECURITY & ACCESS CONTROL
  // ===========================================================================
  static const String resetPassword = '/reset-password';
  static const String permissions = '/permissions';
  static const String security = '/security';
  static const String roles = '/roles';

  // ===========================================================================
  // 3. MAIN & SHELL ROUTES
  // ===========================================================================
  static const String home = '/';
  static const String caseOScreen = '/case0';
  static const String case1Screen = '/case1';
  static const String case2Screen = '/case2';
  static const String case3Screen = '/case3';
  static const String case4Screen = '/case4';

  // ===========================================================================
  // 4. PROFILE & EDIT PROFILE (USER, COMPANY, SHOP)
  // ===========================================================================
  static const String profile = '/profile';
  static const String userProfile = '/profile/user';
  static const String companyProfile = '/company/profile';
  static const String companySeller = '/company/profile';

  // Rute untuk halaman Edit Profil (umum maupun spesifik per entitas)
  static const String editProfile = '/edit-profile';
  static const String editUserProfile = '/profile/edit';
  static const String editCompanyProfile = '/company/profile/edit';
  static const String editCompanySeller = '/company/seller/edit';
  // Alias kompatibilitas jika kode lama masih memanggil nama huruf kecil ini

  // ===========================================================================
  // 5. MATRIX SPHERE
  // ===========================================================================
  static const String system = '/system';
  static const String summary = '/summary';
  static const String monitor = '/monitor';
  static const String attendance = '/attendance';
  
  static const String logger = '/logger';

  // ===========================================================================
  // 6. SELLER SPHERE
  // ===========================================================================
  static const String stream = '/stream';
  static const String liveStreaming = '/live-streaming';
  static const String transaction = '/transaction';
  static const String financial = '/financial';

  static const String sellers = '/sellers';
  static const String product = '/product';
  static const String productDetail = '/product-detail';
  static const String stockProduct = '/stock-product';
  static const String catalog = '/catalog';
  static const String marketing = '/marketing';
  static const String simulation = '/simulation';
  // ===========================================================================
  // 7. ADMIN MIKROTIK
  // ===========================================================================
  static const String members = '/members';
  static const String voucher = '/voucher';
  static const String controller = '/controller';
  static const String account = '/account';

  static const String configMikrotik = '/config-mikrotik';

  static const String pppoe = '/mikrotik/pppoe';
  static const String secrets = '/mikrotik/secrets';
  static const String hotspot = '/mikrotik/hotspot';
  static const String dhcpLeases = '/mikrotik/dhcp-leases';
  static const String interfaces = '/mikrotik/interfaces';
  static const String bridges = '/mikrotik/bridges';
  static const String firewall = '/mikrotik/firewall';
  static const String nat = '/mikrotik/nat';
  static const String mikrotikConfig = '/mikrotik/config';
  // ===========================================================================
  // 7. SHOP SPHERE
  // ===========================================================================
  static const String feedback = '/feedback';
  static const String streaming = '/streaming';
  static const String searching = '/searching';

  static const String orders = '/orders';
  static const String wishlist = '/wishlist';
  static const String subscription = '/subscription';
  static const String wallet = '/wallet';
  static const String promos = '/promos';
  static const String followStore = '/follow-store';
  static const String recentlyViewed = '/recently-viewed';
  static const String addresses = '/addresses';
  static const String reviews = '/reviews';
  static const String resolutionCenter = '/resolution-center';
  static const String help = '/help';
  // ===========================================================================
  // 8. CLIENT CONNECTIVITY & ADMIN MIKROTIK
  // ===========================================================================
  // Tambahkan rute khusus Client Connectivity & Admin Mikrotik di sini bila diperlukan
  static const String topup = '/top-up';
  // ===========================================================================
  // 9. OPERATIONAL, TOOLS & GENERAL FEATURES
  // ===========================================================================
  static const String about = '/about';
  static const String apiKeys = '/api-keys';
  static const String assets = '/assets';
  static const String auditLog = '/audit-log';
  static const String billing = '/billing';
  static const String cart = '/carts';
  static const String chats = '/chating';
  static const String contacts = '/contacts';
  static const String explore = '/explore';
  static const String files = '/files';
  static const String helpCenter = '/help-center';
  static const String integrations = '/integrations';
  static const String notifications = '/notifications';
  static const String scanQr = '/scan-qr';
  static const String settings = '/settings';
  // ===========================================================================
  // 10. OPERATIONAL Kepegawaian
  // ===========================================================================
  static const String attendanceHistory = '/attendance-history';
  static const String attendanceCalendar = '/attendance-calendar';
  static const String management = '/management';
  static const String managementUser = '/management-users';
  static const String reports = '/reports';
  static const String returns = '/returns';
  static const String scanFace = '/scan-face';
  static const String support = '/support';
  static const String tasks = '/tasks';
  static const String team = '/team';
  static const String templates = '/templates';
  static const String users = '/users';
  static const String vendors = '/vendors';
  static const String webhooks = '/webhooks';
  static const String workCalendar = '/work-calendar';
  static const String analytics = '/analytics';
}
