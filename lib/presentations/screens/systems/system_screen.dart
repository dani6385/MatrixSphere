import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matrix_sphere/logic/cubit/system_cubit.dart';
import 'package:matrix_sphere/logic/cubit/system_state.dart';
import 'package:matrix_sphere/models/system_overview_model.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_activity_list_section.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_app_bar.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_app_body.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_app_end_drawer.dart';
import 'package:matrix_sphere/presentations/screens/systems/widgets/system_app_main_drawer.dart';

class SystemScreen extends StatelessWidget {
  final SystemActorScope actorScope;
  final String? currentSellerId;
  final VoidCallback? onOpenCrashlyticsDetail;
  final VoidCallback? onOpenAnalyticsDetail;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onOpenHelpCenter;
  final VoidCallback? onLogout;

  const SystemScreen({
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
  SystemSortOrder _sortOrder = SystemSortOrder.az;
  int _selectedSectionIndex = 0;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SystemCubit, SystemState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage &&
          current.errorMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.errorMessage!),
            backgroundColor: Colors.red,
          ),
        );
      },
      builder: (context, state) {
        final isMatrixSphereAdmin =
            state.actorScope == SystemActorScope.matrixSphere;
        final cubit = context.read<SystemCubit>();

        return Scaffold(
          appBar: SystemAppBar(isMatrixSphereAdmin: isMatrixSphereAdmin),
          drawer: SystemAppMainDrawer(
            actorScope: state.actorScope,
            selectedIndex: _selectedSectionIndex,
            onSelectSection: (index) {
              setState(() => _selectedSectionIndex = index);
            },
            isMatrixSphereAdmin: isMatrixSphereAdmin,
          ),
          endDrawer: SystemAppEndDrawer(
            actorScope: state.actorScope,
            currentSellerId: widget.currentSellerId,
            onOpenSettings: widget.onOpenSettings,
            onOpenHelpCenter: widget.onOpenHelpCenter,
            onLogout: widget.onLogout,
            title: '',
            icon: Icons.settings,
            label: '',
            route: '',
          ),
          body: _buildBody(context, state, cubit, isMatrixSphereAdmin),
        );
      },
    );
  }

  Widget _buildBody(
    BuildContext context,
    SystemState state,
    SystemCubit cubit,
    bool isMatrixSphereAdmin,
  ) {
    if (state.status == SystemStatus.initial ||
        state.status == SystemStatus.loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final data = state.data;

    return RefreshIndicator(
      onRefresh: () async => cubit.loadSystemData(
        scope: state.actorScope,
        sellerId: widget.currentSellerId,
      ),
      child: SystemAppBody(
        data: data,
        isMatrixSphereAdmin: isMatrixSphereAdmin,
        isUpdating: state.status == SystemStatus.updating,
        selectedSectionIndex: _selectedSectionIndex,
        sortOrder: _sortOrder,
        
        onProcessApproval: (approvalId, isApproved) =>
            cubit.processApproval(approvalId, isApproved),
        onResolveViolation: (violationId) =>
            cubit.resolveViolation(violationId),
        onOpenAnalyticsDetail: widget.onOpenAnalyticsDetail,
        onOpenCrashlyticsDetail: widget.onOpenCrashlyticsDetail,
        actorScope: state.actorScope,
        onSortChanged: (SystemSortOrder value) {
          setState(() => _sortOrder = value);
        },
      ),
    );
  }
}
