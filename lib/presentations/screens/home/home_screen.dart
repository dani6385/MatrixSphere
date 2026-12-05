import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/system_cubit.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/presentations/screens/home/widgets/app_main_drawer_items.dart';
import 'package:matrix_sphere/presentations/screens/home/widgets/app_end_drawer.dart';
import 'package:matrix_sphere/presentations/screens/home/widgets/home_appbar.dart';
import 'package:shared_services/shared_services.dart';

class HomeScreen extends StatelessWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const HomeScreen({
    super.key,
    this.actorScope = SystemActorScope.matrixSphere,
    this.currentSellerId,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
    this.onOpenSettings,
    this.onOpenHelpCenter,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SystemCubit>(
      create: (_) =>
          SystemCubit(initialScope: actorScope)
            ..loadSystemData(scope: actorScope, sellerId: currentSellerId),
      child: _SystemView(
        currentSellerId: currentSellerId,
        onOpenCrashlyticsDetail: onOpenCrashlyticsDetail,
        onOpenAnalyticsDetail: onOpenAnalyticsDetail,
        onOpenSettings: onOpenSettings,
        onOpenHelpCenter: onOpenHelpCenter,
        onLogout: onLogout,
      ),
    );
  }
}

class _SystemView extends StatefulWidget {
  final String? currentSellerId;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const _SystemView({
    this.currentSellerId,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
    this.onOpenSettings,
    this.onOpenHelpCenter,
    this.onLogout,
  });

  RtdbService? get dbService => rtdbService;

  @override
  State<_SystemView> createState() => _SystemViewState();
}

class _SystemViewState extends State<_SystemView> {
  late final RtdbService _rtdbService;

  void _closeAnyOpenDrawer() {
    if (Scaffold.of(context).isDrawerOpen) {
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _rtdbService = widget.dbService ?? rtdbService;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        title: 'Matrix Sphere',
        onOpenEndDrawer: () {
          Scaffold.of(context).openEndDrawer();
        },
      ),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: AppMainDrawer(
        dbService: _rtdbService,
        onBeforeNavigate: _closeAnyOpenDrawer,
        onSelectSection: (int value) {},
        //isMatrixSphereAdmin: isMatrixSphereAdmin,
      ),
      endDrawer: AppEndDrawer(
        dbService: _rtdbService,
        onBeforeNavigate: _closeAnyOpenDrawer,
        onRefreshChildData: widget.onOpenSettings,
        onLogoutSuccess: widget.onLogout,
        title: '',
        icon: Icons.settings,
        label: '',
        route: '',
      ),
    );
  }
}
