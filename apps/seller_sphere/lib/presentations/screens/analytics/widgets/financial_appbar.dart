import 'package:flutter/material.dart';
import 'financial_data.dart';

class FinancialAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final FinancialGranularity granularity;
  final bool isSearching;
  final bool isSyncing;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final ValueChanged<FinancialGranularity>? onGranularityChanged;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const FinancialAppBar({
    super.key,
    this.title = 'Keuangan & Cashflow',
    this.granularity = FinancialGranularity.monthly,
    this.isSearching = false,
    this.isSyncing = false,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onGranularityChanged,
    this.onRefresh,
    this.onOpenEndDrawer,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 2);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 2,
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari periode (misal: Okt, 2026)...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                Text(
                  granularity == FinancialGranularity.monthly
                      ? 'Rekap Bulanan • matrix_cashflow'
                      : 'Rekap Tahunan • matrix_cashflow',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari periode',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onGranularityChanged != null)
          PopupMenuButton<FinancialGranularity>(
            icon: const Icon(Icons.tune),
            tooltip: 'Granularitas periode',
            initialValue: granularity,
            onSelected: onGranularityChanged,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: FinancialGranularity.monthly,
                child: Text('Bulanan'),
              ),
              PopupMenuItem(
                value: FinancialGranularity.yearly,
                child: Text('Tahunan'),
              ),
            ],
          ),
        if (!isSearching && onRefresh != null)
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sinkronkan ulang',
            onPressed: isSyncing ? null : onRefresh,
          ),
        if (!isSearching && onOpenEndDrawer != null)
          IconButton(
            icon: const Icon(Icons.account_circle_outlined),
            tooltip: 'Profil & Panel',
            onPressed: onOpenEndDrawer,
          ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(2),
        child: isSyncing
            ? const LinearProgressIndicator(minHeight: 2)
            : const SizedBox(height: 2),
      ),
    );
  }
}
