import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/ui/screens/attendance/attendance_screen.dart';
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
        path: AppRoutes.streaming,
        name: 'Systems',
        builder: (context, state) => const StreamingScreen(),
      ),
    ],
  ),

  // Branch 2: Analitik / Analytics
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.analytics,
        name: 'analytics',
        builder: (context, state) => const TransactionScreen(),
      ),
    ],
  ),

  // Branch 3: Transaksi & Proyek / Transactions
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.transactions,
        name: 'transactions',
        builder: (context, state) => const ProductScreen(),
      ),
    ],
  ),

  // Branch 4: Kehadiran / Attendance
  /*StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.attendance,
        name: 'attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
    ],
  ),*/
];