import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';

import 'app_extractor.dart';


final List<StatefulShellBranch> appBranches = <StatefulShellBranch>[
  // Branch 0: Beranda / Home (rute default di dalam shell)
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  ),

  // Branch 1: Persetujuan / Systems
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.system,
        name: 'Systems',
        builder: (context, state) => const MemberScreen(),
      ),
    ],
  ),

  // Branch 2: Analitik / Analytics
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.summary,
        name: 'summary',
        builder: (context, state) => const VoucherScreen(),
      ),
    ],
  ),

  // Branch 3: Transaksi & Proyek / Transactions
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.monitor,
        name: 'monitor',
        builder: (context, state) => const ControllerScreen(),
      ),
    ],
  ),

  // Branch 4: Kehadiran / Attendance
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.attendance,
        name: 'attendance',
        builder: (context, state) => const AccountScreen(),
      ),
    ],
  ),
];