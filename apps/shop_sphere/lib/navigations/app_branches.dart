//matrixsphere/apps/shop_sphere/lib/navigations/app_branches.dart
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'app_extractor.dart';

final List<StatefulShellBranch> appBranches = <StatefulShellBranch>[
  // Branch 0: Beranda / Home
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: 'shop_home',
        builder: (context, state) => const ShopHomeScreen(),
      ),
    ],
  ),

  // Branch 1: Feed / Follow Toko
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.streaming,
        name: 'shop_live',
        builder: (context, state) => const FollowingScreen(),
      ),
    ],
  ),

  // Branch 2: Live Streaming dari Seller
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.cart,
        name: 'shop_cart',
        builder: (context, state) => const ShopLiveScreen(),
      ),
    ],
  ),

  // Branch 3: Keranjang / Checkout
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.followStore,
        name: 'shop_follow',
        builder: (context, state) => const ShopCartScreen(),
      ),
    ],
  ),

  // Branch 4: Pesanan / Riwayat Transaksi
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.orders,
        name: 'shop_orders',
        builder: (context, state) => const OrderScreen(),
      ),
    ],
  ),
];
