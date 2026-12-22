import 'package:flutter/material.dart';

class ManagementAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isSearching;
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onToggleSearch;
  final VoidCallback? onAddWorker;

  const ManagementAppBar({
    super.key,
    this.title = 'Manajemen Pekerja',
    this.isSearching = false,
    this.searchController,
    this.onSearchChanged,
    this.onToggleSearch,
    this.onAddWorker,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: isSearching
          ? TextField(
              controller: searchController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Cari nama, jabatan, atau divisi...',
                border: InputBorder.none,
              ),
              onChanged: onSearchChanged,
            )
          : Text(title),
      actions: [
        if (onToggleSearch != null)
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            tooltip: isSearching ? 'Tutup Pencarian' : 'Cari Pekerja',
            onPressed: onToggleSearch,
          ),
        if (onAddWorker != null)
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined),
            tooltip: 'Tambah Pekerja',
            onPressed: onAddWorker,
          ),
      ],
    );
  }
}
