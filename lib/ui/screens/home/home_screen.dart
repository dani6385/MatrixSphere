import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/system_cubit.dart';
import 'package:matrix_sphere/models/company_profile_model.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/home_appbar.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/home_drawer_items.dart';
import 'package:matrix_sphere/widgets/app_end_drawer.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';

class HomeScreen extends StatelessWidget {
  final RtdbService? dbService;
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const HomeScreen({
    super.key,
    this.dbService,
    this.actorScope = SystemActorScope.matrixSphere,
    this.currentSellerId,
    this.onOpenSettings,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SystemCubit>(
      create: (_) =>
          SystemCubit(initialScope: actorScope)
            ..loadSystemData(scope: actorScope, sellerId: currentSellerId),
      child: _HomeView(
        dbService: dbService,
        actorScope: actorScope,
        currentSellerId: currentSellerId,
        onOpenSettings: onOpenSettings,
        onLogout: onLogout,
      ),
    );
  }
}

class _HomeView extends StatefulWidget {
  final RtdbService? dbService;
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onLogout;

  const _HomeView({
    this.dbService,
    required this.actorScope,
    this.currentSellerId,
    this.onOpenSettings,
    this.onLogout,
  });

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final RtdbService _rtdbService;
  late final Stream<DatabaseEvent> _companyStream;
  Stream<DatabaseEvent>? _userStream;
  String? _boundUid;
  User? _currentUser;

  @override
  void initState() {
    super.initState();
    _rtdbService = widget.dbService ?? rtdbService;
    _companyStream = _rtdbService.ref('company_profile').onValue;
    _syncUserStream();
  }

  void _syncUserStream() {
    final user = FirebaseAuth.instance.currentUser;
    _currentUser = user;
    final uid = user?.uid;

    if (uid != _boundUid) {
      _boundUid = uid;
      _userStream = uid != null
          ? _rtdbService.ref('members/matrix_member/$uid').onValue
          : null;
    }
  }

  void _closeAnyOpenDrawer() {
    final state = _scaffoldKey.currentState;
    if (state == null) return;
    if (state.isDrawerOpen) state.closeDrawer();
    if (state.isEndDrawerOpen) state.closeEndDrawer();
  }

  void _openDrawerSafe() {
    final state = _scaffoldKey.currentState;
    if (state == null) return;

    if (state.isEndDrawerOpen) {
      state.closeEndDrawer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scaffoldKey.currentState?.openDrawer();
      });
      return;
    }

    if (!state.isDrawerOpen) {
      state.openDrawer();
    }
  }

  void _openEndDrawerSafe() {
    final state = _scaffoldKey.currentState;
    if (state == null) return;

    if (state.isDrawerOpen) {
      state.closeDrawer();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _scaffoldKey.currentState?.openEndDrawer();
      });
      return;
    }

    if (!state.isEndDrawerOpen) {
      state.openEndDrawer();
    }
  }

  void _navigateAfterClosingDrawer(VoidCallback action) {
    _closeAnyOpenDrawer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) action();
    });
  }

  @override
  Widget build(BuildContext context) {
    _syncUserStream();

    final currentUser = _currentUser;
    final email = currentUser?.email ?? 'user@email.com';
    final bottomInset = MediaQuery.paddingOf(context).bottom + 96;

    return Scaffold(
      key: _scaffoldKey,
      appBar: HomeAppBar(
        title: 'Matrix Sphere',
        onOpenDrawer: _openDrawerSafe,
        onOpenEndDrawer: _openEndDrawerSafe,
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,

      // MAIN DRAWER (Kiri): Menampilkan Profil Company
      drawer: StreamBuilder<DatabaseEvent>(
        stream: _companyStream,
        builder: (drawerContext, snapshot) {
          Map<dynamic, dynamic>? rawCompanyData;
          final rawValue = snapshot.data?.snapshot.value;
          if (rawValue is Map<dynamic, dynamic>) {
            rawCompanyData = rawValue;
          }

          final company = CompanyProfileModel.fromMap(rawCompanyData);

          return SharedProjectDrawer(
            menuBuilder: (menuContext, currentRoute) {
              return getDrawerSideMenuItems(menuContext, currentRoute);
            },
            header: UserAccountsDrawerHeader(
              decoration: const BoxDecoration(color: Colors.blue),
              currentAccountPicture: CircleAvatar(
                backgroundColor: Colors.white,
                backgroundImage: company.hasLogo
                    ? NetworkImage(company.logoUrl!)
                    : null,
                child: !company.hasLogo
                    ? const Icon(Icons.apartment, size: 40, color: Colors.blue)
                    : null,
              ),
              accountName: Text(company.name),
              accountEmail: Text(company.email),
              onDetailsPressed: () {
                _navigateAfterClosingDrawer(() {
                  AppNavigation.openCompanyProfile(context);
                });
              },
            ),
          );
        },
      ),

      // END DRAWER (Kanan): Menampilkan Profil User Aktif
      endDrawer: _userStream == null
          ? _buildUserEndDrawer(
              context: context,
              displayName: currentUser?.displayName ?? 'Pengguna MatrixSphere',
              email: email,
              photoUrl: currentUser?.photoURL,
            )
          : StreamBuilder<DatabaseEvent>(
              stream: _userStream,
              builder: (endDrawerContext, snapshot) {
                final rawValue = snapshot.data?.snapshot.value;
                final userData = rawValue is Map<dynamic, dynamic>
                    ? rawValue
                    : <dynamic, dynamic>{};

                final displayName =
                    userData['name']?.toString() ??
                    currentUser?.displayName ??
                    'Pengguna MatrixSphere';
                final photoUrl =
                    userData['photoUrl']?.toString() ?? currentUser?.photoURL;
                final bannerUrl =
                    userData['bannerUrl']?.toString() ?? currentUser?.photoURL;

                return _buildUserEndDrawer(
                  context: endDrawerContext,
                  displayName: displayName,
                  email: email,
                  photoUrl: photoUrl,
                  bannerUrl: bannerUrl,
                );
              },
            ),

      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset),
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Padding(
              padding: EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, Selamat Datang!',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ini adalah tampilan standar halaman utama (Home) Matrix Sphere. Silakan pilih menu di samping atau navigasi bawah untuk mulai menggunakan fitur lainnya.',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Menu Cepat',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(
              Icons.system_security_update,
              color: Colors.blue,
            ),
            title: const Text('Persetujuan (System)'),
            subtitle: const Text('Kelola daftar persetujuan toko'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              // Navigasi ke SystemScreen jika diperlukan
            },
          ),
        ],
      ),
    );
  }

  Widget _buildUserEndDrawer({
    required BuildContext context,
    required String displayName,
    required String email,
    required String? photoUrl,
    String? bannerUrl,
  }) {
    final hasBanner = bannerUrl != null && bannerUrl.isNotEmpty;

    return SharedProjectDrawer(
      header: UserAccountsDrawerHeader(
        decoration: BoxDecoration(
          color: Colors.blue,
          image: hasBanner
              ? DecorationImage(
                  image: NetworkImage(bannerUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withValues(alpha: 0.35),
                    BlendMode.darken,
                  ),
                )
              : null,
        ),
        currentAccountPicture: CircleAvatar(
          backgroundColor: Colors.white,
          backgroundImage: (photoUrl != null && photoUrl.isNotEmpty)
              ? NetworkImage(photoUrl)
              : null,
          child: (photoUrl == null || photoUrl.isEmpty)
              ? const Icon(Icons.person, size: 40, color: Colors.blue)
              : null,
        ),
        accountName: Text(displayName),
        accountEmail: Text(email),
        onDetailsPressed: () {
          _navigateAfterClosingDrawer(() {
            AppNavigation.openUserProfile(this.context);
          });
        },
      ),
      menuBuilder: (menuContext, currentRoute) {
        return getEndDrawerSideMenuItems(
          menuContext,
          currentRoute: '/home',
          onRefreshChildData: widget.onOpenSettings,
          onLogoutSuccess: widget.onLogout,
        );
      },
    );
  }
}
