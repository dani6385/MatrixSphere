import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/screens/attendance/attendance_screen.dart';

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
        path: AppRoutes.liveStreaming,
        name: 'Systems',
        builder: (context, state) => const LiveStreamingScreen(),
      ),
    ],
  ),

  // Branch 2: Analitik / Analytics
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.transaction,
        name: 'summary',
        builder: (context, state) => const TransactionScreen(),
      ),
    ],
  ),

  // Branch 3: Transaksi & Proyek / Transactions
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.financial,
        name: 'monitor',
        builder: (context, state) => const FinancialScreen(),
      ),
    ],
  ),

  // Branch 4: Kehadiran / Attendance
  StatefulShellBranch(
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.attendance,
        name: 'attendance',
        builder: (context, state) => const AttendanceScreen(),
      ),
    ],
  ),
];