import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_ui/shared_ui.dart';

typedef ProjectMenuBuilder = List<SideMenuItem> Function(
    BuildContext context, String currentRoute);

class SharedProjectDrawer extends StatelessWidget {
  final ProjectMenuBuilder menuBuilder;
  final Widget header;

  const SharedProjectDrawer({
    super.key,
    required this.menuBuilder,
    required this.header,
  });

  String _resolveCurrentRoute(BuildContext context) {
    try {
      final uri = GoRouterState.of(context).uri.toString();
      if (uri.isNotEmpty) return uri;
    } catch (_) {
      // Fallback jika context tidak berada di bawah GoRouterState
    }
    return ModalRoute.of(context)?.settings.name ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final String currentRoute = _resolveCurrentRoute(context);
    final List<SideMenuItem> menuList = menuBuilder(context, currentRoute);

    return SideMenu(
      header: header,
      items: menuList,
      selectedRoute: currentRoute,
      children: const [],
    );
  }
}