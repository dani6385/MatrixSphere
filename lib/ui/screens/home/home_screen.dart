import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/system_cubit.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/drawer_item.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/end_drawer_item.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/home_appbar.dart';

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

  @override
  State<_SystemView> createState() => _SystemViewState();
}

class _SystemViewState extends State<_SystemView> {
  int _selectedSectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        title: 'Matrix Sphere',
        onOpenEndDrawer: () {
          Scaffold.of(context).openEndDrawer();
        },
      ),
      drawer: AppMainDrawer(
        selectedIndex: _selectedSectionIndex,
        onSelectSection: (index) {
          setState(() => _selectedSectionIndex = index);
        },
      ),
      endDrawer: AppEndDrawer(
        currentSellerId: widget.currentSellerId,
        onOpenSettings: widget.onOpenSettings,
        onOpenHelpCenter: widget.onOpenHelpCenter,
        onLogout: widget.onLogout,
        title: '',
        icon: Icons.settings,
        label: '',
        route: '',
      ),
    );
  }
}
