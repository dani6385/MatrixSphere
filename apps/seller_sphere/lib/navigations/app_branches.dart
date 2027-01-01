import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/screens/attendance/attendance_screen.dart';
import 'package:shared_services/shared_services.dart';

import 'app_extractor.dart';
import 'seller_role_guard.dart';

final List<StatefulShellBranch> appBranches = <StatefulShellBranch>[
  // Branch 0: Beranda / Home (rute default di dalam shell)
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: 'seller_home',
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  ),

  // Branch 1: Live Streaming
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.liveStreaming,
        name: 'seller_live_streaming',
        builder: (context, state) => const LiveStreamingScreen(),
      ),
    ],
  ),

  // Branch 2: Transaksi
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.transaction,
        name: 'seller_transaction',
        builder: (context, state) => const TransactionScreen(),
      ),
    ],
  ),

  // Branch 3: Keuangan
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.financial,
        name: 'seller_financial',
        builder: (context, state) => const FinancialScreen(),
      ),
    ],
  ),

  // Branch 4: Absensi / Kehadiran
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.attendance,
        name: 'seller_attendance',
        builder: (context, state) => ListenableBuilder(
          listenable: SellerRoleGuard.instance,
          builder: (context, _) {
            final shopId = SellerRoleGuard.instance.session.shopId?.trim();
            return AttendanceScreen(
              appSource: MatrixAppSource.sellerSphere,
              shopId: (shopId != null && shopId.isNotEmpty) ? shopId : null,
            );
          },
        ),
      ),
    ],
  ),
];
