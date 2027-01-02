import 'package:flutter/material.dart';

class SystemAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenApprovalLog;

  const SystemAppBar({
    super.key,
    this.title = 'System Control Center',
    this.onRefresh,
    this.onOpenApprovalLog,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      centerTitle: true,
      elevation: 0,
      leading: Builder(
        builder: (context) => IconButton(
          icon: const Icon(Icons.menu),
          tooltip: 'Menu Utama',
          onPressed: () => Scaffold.of(context).openDrawer(),
        ),
      ),
      actions: [
        if (onOpenApprovalLog != null)
          IconButton(
            icon: const Icon(Icons.fact_check_outlined),
            tooltip: 'Log Approval Pekerja',
            onPressed: onOpenApprovalLog,
          ),
        if (onRefresh != null)
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Perbarui Data Sistem',
            onPressed: onRefresh,
          ),
        Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Filter Sistem',
            onPressed: () => Scaffold.of(context).openEndDrawer(),
          ),
        ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}
