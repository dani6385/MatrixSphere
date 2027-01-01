import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class SearchingBody extends StatefulWidget {
  final String? initialQuery;

  const SearchingBody({
    super.key,
    this.initialQuery,
  });

  @override
  State<SearchingBody> createState() => _SearchingBodyState();
}

class _SearchingBodyState extends State<SearchingBody> {
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  bool _isListOpen = true;
  bool _isSortPanelOpen = true;
  bool _showRecentSearches = false;
  int _selectedSortIndex = 1; // 1: Paling sesuai
  String _query = '';
  List<String> _recentSearches = const <String>[];

  static const List<String> _sortOptions = [
    'Terdekat dari lokasi',
    'Paling sesuai',
    'Harga terendah',
    'Harga tertinggi',
    'Terbaru',
    'Ulasan',
    'Terlaris',
  ];

  List<String> get _filteredRecentSearches {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _recentSearches;
    return _recentSearches
        .where((term) => term.toLowerCase().contains(q))
        .toList(growable: false);
  }

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery ?? '';
    _query = initial;
    _searchController = TextEditingController(text: initial);
    _searchFocusNode = FocusNode()..addListener(_handleFocusChange);
    unawaited(_loadRecentSearches());
  }

  @override
  void dispose() {
    _searchFocusNode
      ..removeListener(_handleFocusChange)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    if (_searchFocusNode.hasFocus && !_showRecentSearches) {
      setState(() => _showRecentSearches = true);
    } else if (!_searchFocusNode.hasFocus && _showRecentSearches) {
      setState(() => _showRecentSearches = false);
    }
  }

  Future<void> _loadRecentSearches() async {
    final loaded = await SearchHistoryService.load();
    if (!mounted) return;
    setState(() => _recentSearches = loaded);
  }

  Future<void> _submitSearch(String rawQuery) async {
    final clean = rawQuery.trim();
    setState(() {
      _query = clean;
      _showRecentSearches = false;
    });
    _searchFocusNode.unfocus();

    if (clean.isEmpty) return;

    if (_searchController.text != clean) {
      _searchController.value = TextEditingValue(
        text: clean,
        selection: TextSelection.collapsed(offset: clean.length),
      );
    }

    final updated = await SearchHistoryService.add(clean);
    if (!mounted) return;
    setState(() => _recentSearches = updated);
  }

  Future<void> _removeRecentSearch(String term) async {
    final updated = await SearchHistoryService.remove(term);
    if (!mounted) return;
    setState(() => _recentSearches = updated);
  }

  Future<void> _clearRecentSearches() async {
    await SearchHistoryService.clear();
    if (!mounted) return;
    setState(() => _recentSearches = const <String>[]);
  }

  void _toggleListOpen() {
    setState(() => _isListOpen = !_isListOpen);
  }

  void _toggleSortPanelOpen() {
    setState(() => _isSortPanelOpen = !_isSortPanelOpen);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visibleRecent = _filteredRecentSearches;

    return SafeArea(
      child: CustomScrollView(
        slivers: [
          // Kolom pencarian + panel Pencarian Terakhir yang menempel di bawahnya
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            sliver: SliverToBoxAdapter(
              child: TapRegion(
                onTapOutside: (_) {
                  if (_showRecentSearches || _searchFocusNode.hasFocus) {
                    _searchFocusNode.unfocus();
                    setState(() => _showRecentSearches = false);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            focusNode: _searchFocusNode,
                            textInputAction: TextInputAction.search,
                            onTap: () {
                              if (!_showRecentSearches) {
                                setState(() => _showRecentSearches = true);
                              }
                            },
                            onChanged: (value) {
                              setState(() {
                                _query = value;
                                _showRecentSearches = true;
                              });
                            },
                            onSubmitted: (value) =>
                                unawaited(_submitSearch(value)),
                            decoration: InputDecoration(
                              hintText: 'Cari produk di Shop Sphere...',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() {
                                          _query = '';
                                          _showRecentSearches = true;
                                        });
                                        _searchFocusNode.requestFocus();
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                      tooltip: 'Hapus teks',
                                    )
                                  : null,
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.45),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: FilledButton.tonal(
                            onPressed: () {},
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Icon(Icons.image_search_rounded),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 48,
                          width: 48,
                          child: IconButton.outlined(
                            onPressed: _toggleListOpen,
                            style: IconButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            tooltip: _isListOpen ? 'Tutup List' : 'Buka List',
                            icon: AnimatedRotation(
                              turns: _isListOpen ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 240),
                              child: const Icon(Icons.expand_more_rounded),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Panel dropdown Pencarian Terakhir (tampil saat kolom diketuk,
                    // tertutup otomatis setelah mencari / kehilangan fokus).
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeInOutCubic,
                      alignment: Alignment.topCenter,
                      child: _showRecentSearches
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Card(
                                elevation: 2,
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  side: BorderSide(
                                    color: colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        6,
                                        6,
                                        4,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.history_rounded,
                                            size: 18,
                                            color: colorScheme.primary,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              'Pencarian Terakhir',
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                            ),
                                          ),
                                          if (_recentSearches.isNotEmpty)
                                            TextButton(
                                              onPressed: () => unawaited(
                                                _clearRecentSearches(),
                                              ),
                                              child: const Text('Hapus Semua'),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (visibleRecent.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          14,
                                          4,
                                          14,
                                          14,
                                        ),
                                        child: Text(
                                          _recentSearches.isEmpty
                                              ? 'Belum ada pencarian terakhir.'
                                              : 'Tidak ada riwayat yang cocok.',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      )
                                    else
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxHeight: 240,
                                        ),
                                        child: ListView.separated(
                                          shrinkWrap: true,
                                          padding: const EdgeInsets.only(
                                            bottom: 6,
                                          ),
                                          itemCount: visibleRecent.length,
                                          separatorBuilder: (_, _) => Divider(
                                            height: 1,
                                            indent: 48,
                                            endIndent: 12,
                                            color: colorScheme.outlineVariant
                                                .withValues(alpha: 0.45),
                                          ),
                                          itemBuilder: (context, index) {
                                            final term = visibleRecent[index];
                                            return ListTile(
                                              dense: true,
                                              leading: Icon(
                                                Icons.history_rounded,
                                                size: 18,
                                                color: colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                              title: Text(
                                                term,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              trailing: IconButton(
                                                tooltip: 'Hapus',
                                                icon: const Icon(
                                                  Icons.close_rounded,
                                                  size: 18,
                                                ),
                                                onPressed: () => unawaited(
                                                  _removeRecentSearch(term),
                                                ),
                                              ),
                                              onTap: () => unawaited(
                                                _submitSearch(term),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Kartu banner pencarian dengan gambar
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.camera_alt_outlined,
                          color: colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Cari Produk Pakai Gambar',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Pilih foto dari galeri atau ambil gambar produk',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {},
                        child: const Text('Pilih Foto'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Kategori cepat
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            sliver: SliverToBoxAdapter(
              child: Text(
                'Kategori Populer',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 42,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: 6,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  const categories = [
                    'Semua',
                    'Elektronik',
                    'Fashion',
                    'Rumah Tangga',
                    'Aksesoris',
                    'Perlengkapan',
                  ];
                  final isSelected = index == 0;
                  return ChoiceChip(
                    label: Text(categories[index]),
                    selected: isSelected,
                    onSelected: (_) {},
                  );
                },
              ),
            ),
          ),

          // Header hasil produk + tombol animasi buka/tutup list & sortir
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Rekomendasi & Hasil Produk',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _toggleSortPanelOpen,
                    icon: Icon(
                      _isSortPanelOpen
                          ? Icons.unfold_less_rounded
                          : Icons.unfold_more_rounded,
                      size: 18,
                    ),
                    label: const Text('Sortir'),
                  ),
                  TextButton.icon(
                    onPressed: _toggleListOpen,
                    icon: Icon(
                      _isListOpen
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 18,
                    ),
                    label: Text(_isListOpen ? 'Tutup' : 'Buka'),
                  ),
                ],
              ),
            ),
          ),

          // Animasi buka/tutup bar sortir
          SliverToBoxAdapter(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOutCubic,
              child: _isSortPanelOpen
                  ? SizedBox(
                      height: 42,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: _sortOptions.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final label = _sortOptions[index];
                          return ChoiceChip(
                            label: Text(label),
                            selected: _selectedSortIndex == index,
                            onSelected: (_) {
                              setState(() => _selectedSortIndex = index);
                            },
                          );
                        },
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // Animasi list/grid produk terbuka & tertutup
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              110 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            sliver: SliverToBoxAdapter(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.topCenter,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SizeTransition(
                        sizeFactor: animation,
                        alignment: Alignment.topCenter,
                        child: child,
                      ),
                    );
                  },
                  child: _isListOpen
                      ? GridView.builder(
                          key: const ValueKey('open_product_list'),
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemCount: 6,
                          itemBuilder: (context, index) {
                            return Card(
                              clipBehavior: Clip.antiAlias,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              child: InkWell(
                                onTap: () {},
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Container(
                                        width: double.infinity,
                                        color: colorScheme
                                            .surfaceContainerHighest
                                            .withValues(alpha: 0.5),
                                        child: Icon(
                                          Icons.image_outlined,
                                          size: 42,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(10),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Nama Produk ${index + 1}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Rp 125.000',
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              color: colorScheme.primary,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.storefront_outlined,
                                                size: 14,
                                                color: theme
                                                    .textTheme.bodySmall?.color,
                                              ),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  'Nama Toko',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      theme.textTheme.bodySmall,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        )
                      : Card(
                          key: const ValueKey('closed_product_list'),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          child: ListTile(
                            onTap: _toggleListOpen,
                            leading: const Icon(Icons.view_list_rounded),
                            title: const Text('List Produk Tertutup'),
                            subtitle: const Text(
                              'Ketuk untuk membuka kembali daftar produk',
                            ),
                            trailing: const Icon(Icons.keyboard_arrow_down),
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
