import 'package:flutter/material.dart';
//import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/home_appbar.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/drawer_item.dart';
import 'package:matrix_sphere/ui/screens/home/widgets/end_drawer_item.dart';

class HomeScreen extends StatelessWidget {
  final String? currentSellerId;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const HomeScreen({
    super.key,
    this.currentSellerId,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
    this.onOpenSettings,
    this.onOpenHelpCenter,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    /*return BlocProvider<HomeCubit>(
      create: (_) =>
          HomeCubit(initialScope: actorScope)
            ..loadHomeData(scope: actorScope, sellerId: currentSellerId),
      child: _HomeView(
        currentSellerId: currentSellerId,
        onOpenCrashlyticsDetail: onOpenCrashlyticsDetail,
        onOpenAnalyticsDetail: onOpenAnalyticsDetail,
        onOpenSettings: onOpenSettings,
        onOpenHelpCenter: onOpenHelpCenter,
        onLogout: onLogout,
      ),
    );*/
    throw UnimplementedError();
  }
}

class _HomeView extends StatefulWidget {
  final String? currentSellerId;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const _HomeView({
    this.currentSellerId,
    this.onOpenCrashlyticsDetail,
    this.onOpenAnalyticsDetail,
    this.onOpenSettings,
    this.onOpenHelpCenter,
    this.onLogout,
  });

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  int _selectedSectionIndex = 0;

  @override
  Widget build(BuildContext context) {
        return Scaffold(
          appBar: HomeAppBar(),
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
          body: IndexedStack(
            index: _selectedSectionIndex,
            children: [
              // Halaman utama (Dashboard)
              Center(child: Text('Dashboard')),
              // Halaman Analytics
              Center(child: Text('Analytics')),
              // Halaman Crashlytics
              Center(child: Text('Crashlytics')),
            ],
          )
        );
      }
  }
