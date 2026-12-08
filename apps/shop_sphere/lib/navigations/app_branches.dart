//matrixsphere/apps/navigations/app_branches.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';

String _currentUserId(GoRouterState state) {
  final extraUid = state.extra is Map<String, dynamic>
      ? (state.extra as Map<String, dynamic>)['userId']?.toString()
      : null;
  final authUid = FirebaseAuth.instance.currentUser?.uid;
  if (extraUid != null && extraUid.isNotEmpty) return extraUid;
  return authUid ?? '';
}

final List<StatefulShellBranch> appBranches = <StatefulShellBranch>[
  // Branch 0: Beranda / Katalog Toko
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: 'shop_home',
        builder: (context, state) {
          final uid = _currentUserId(state);
          return ShopHomeScreen(userId: uid);
        },
      ),
    ],
  ),

  // Branch 1: Pencarian / Jelajah Produk & Toko
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.explore,
        name: 'shop_explore',
        builder: (context, state) {
          final uid = _currentUserId(state);
          return ShopExploreScreen(userId: uid);
        },
      ),
    ],
  ),

  // Branch 2: Wishlist / Produk Favorit (Pengganti Profile)
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes
            .wishlist, // Pastikan rute ini ditambahkan di app_routes.dart
        name: 'shop_wishlist',
        builder: (context, state) {
          final uid = _currentUserId(state);
          return ShopWishlistScreen(userId: uid);
        },
      ),
    ],
  ),

  // Branch 3: Keranjang / Checkout
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.cart,
        name: 'shop_cart',
        builder: (context, state) {
          final uid = _currentUserId(state);
          return ShopCartScreen(userId: uid);
        },
      ),
    ],
  ),

  // Branch 4: Pesanan / Riwayat Transaksi
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.orders,
        name: 'shop_orders',
        builder: (context, state) {
          final uid = _currentUserId(state);
          return ShopOrderScreen(userId: uid);
        },
      ),
    ],
  ),
];
