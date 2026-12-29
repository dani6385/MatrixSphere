import 'package:flutter/material.dart';
import 'package:seller_sphere/presentations/screens/transaction/data/transaction_data.dart';


class TransactionAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final int totalCount;
  final bool isSearching;
  final bool isSyncing;
  final TransactionType? typeFilter;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final ValueChanged<TransactionType?>? onTypeFilterChanged;
  final VoidCallback? onRefresh;
  final VoidCallback? onOpenEndDrawer;

  const TransactionAppBar({
    super.key,
    this.title = 'Transaksi',
    this.totalCount = 0,
    this.isSearching = false,
    this.isSyncing = false,
    this.typeFilter,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onTypeFilterChanged,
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
                hintText: 'Cari kode, judul, atau channel...',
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
                  '$totalCount transaksi tercatat',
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
            tooltip: isSearching ? 'Tutup pencarian' : 'Cari transaksi',
            onPressed: onToggleSearch,
          ),
        if (!isSearching && onTypeFilterChanged != null)
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter tipe transaksi',
            onSelected: (value) {
              if (value == 'all') onTypeFilterChanged!(null);
              if (value == 'income') {
                onTypeFilterChanged!(TransactionType.income);
              }
              if (value == 'expense') {
                onTypeFilterChanged!(TransactionType.expense);
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'all', child: Text('Semua tipe')),
              PopupMenuItem(value: 'income', child: Text('Pemasukan')),
              PopupMenuItem(value: 'expense', child: Text('Pengeluaran')),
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
