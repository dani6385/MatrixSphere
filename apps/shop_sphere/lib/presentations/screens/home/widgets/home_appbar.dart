import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

class HomeAppBar extends StatefulWidget implements PreferredSizeWidget {
  final VoidCallback? onSearch;
  final ValueChanged<String>? onSubmitSearch;
  final VoidCallback? onNotification;
  final String historyKey;

  const HomeAppBar({
    super.key,
    this.onSearch,
    this.onSubmitSearch,
    this.onNotification,
    this.historyKey = SearchHistoryService.defaultKey,
  });

  @override
  State<HomeAppBar> createState() => _HomeAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _HomeAppBarState extends State<HomeAppBar>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();

  late final AnimationController _animController;
  late final Animation<double> _curve;

  OverlayEntry? _overlayEntry;
  List<String> _history = const <String>[];
  bool _isSearching = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _curve = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    unawaited(_loadHistory());
  }

  @override
  void dispose() {
    _removeOverlay();
    _animController.dispose();
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    try {
      final items = await SearchHistoryService.load(key: widget.historyKey);
      if (!mounted) return;
      setState(() => _history = items);
      _overlayEntry?.markNeedsBuild();
    } catch (_) {}
  }

  void _openSearch() {
    if (_isSearching) return;
    setState(() => _isSearching = true);
    _insertOverlay();
    unawaited(_loadHistory());
    unawaited(_animController.forward());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _isSearching) {
        _focusNode.requestFocus();
      }
    });
  }

  Future<void> _closeSearch({bool clearText = false}) async {
    if (!_isSearching) return;
    _focusNode.unfocus();
    await _animController.reverse();
    _removeOverlay();
    if (!mounted) return;
    setState(() {
      _isSearching = false;
      if (clearText) {
        _searchController.clear();
        _query = '';
      }
    });
  }

  Future<void> _submitQuery(String raw) async {
    final clean = raw.trim();
    if (clean.isEmpty) return;

    try {
      final updated = await SearchHistoryService.add(
        clean,
        key: widget.historyKey,
      );
      if (mounted) {
        setState(() => _history = updated);
      }
    } catch (_) {}

    await _closeSearch(clearText: false);
    if (!mounted) return;

    if (widget.onSubmitSearch != null) {
      widget.onSubmitSearch!(clean);
      return;
    }
    if (widget.onSearch != null) {
      widget.onSearch!();
      return;
    }
    unawaited(
      context.push(
        Uri(
          path: AppRoutes.searching,
          queryParameters: <String, String>{'q': clean},
        ).toString(),
      ),
    );
  }

  Future<void> _removeHistoryItem(String item) async {
    try {
      final updated = await SearchHistoryService.remove(
        item,
        key: widget.historyKey,
      );
      if (!mounted) return;
      setState(() => _history = updated);
      _overlayEntry?.markNeedsBuild();
    } catch (_) {}
  }

  Future<void> _clearAllHistory() async {
    try {
      await SearchHistoryService.clear(key: widget.historyKey);
      if (!mounted) return;
      setState(() => _history = const <String>[]);
      _overlayEntry?.markNeedsBuild();
    } catch (_) {}
  }

  void _insertOverlay() {
    _removeOverlay();
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => _buildHistoryOverlay(overlayContext),
    );
    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  List<String> get _filteredHistory {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _history;
    return _history
        .where((item) => item.toLowerCase().contains(q))
        .toList(growable: false);
  }

  Widget _buildHistoryOverlay(BuildContext overlayContext) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final screenSize = MediaQuery.sizeOf(context);
    final topBarBottom =
        MediaQuery.paddingOf(context).top + widget.preferredSize.height;

    final filtered = _filteredHistory;
    final trimmedQuery = _query.trim();

    return Stack(
      children: [
        // Scrim area di bawah AppBar untuk menutup pencarian saat diketuk.
        Positioned(
          top: topBarBottom,
          left: 0,
          right: 0,
          bottom: 0,
          child: FadeTransition(
            opacity: _curve,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(_closeSearch()),
              child: const ColoredBox(color: Colors.black45),
            ),
          ),
        ),
        // Panel riwayat pencarian yang meluncur dari bawah AppBar.
        CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: Offset(0, topBarBottom),
          child: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: screenSize.width,
              child: FadeTransition(
                opacity: _curve,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, -0.06),
                    end: Offset.zero,
                  ).animate(_curve),
                  child: Container(
                    constraints: BoxConstraints(
                      maxHeight: screenSize.height * 0.48,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(18),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (trimmedQuery.isNotEmpty)
                          ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.search_rounded,
                              color: colorScheme.primary,
                            ),
                            title: Text(
                              'Cari "$trimmedQuery"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onTap: () => unawaited(_submitQuery(trimmedQuery)),
                          ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
                          child: Row(
                            children: [
                              Icon(
                                Icons.history_rounded,
                                size: 18,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Riwayat Pencarian',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (_history.isNotEmpty)
                                TextButton(
                                  onPressed: () =>
                                      unawaited(_clearAllHistory()),
                                  child: const Text('Hapus Semua'),
                                ),
                            ],
                          ),
                        ),
                        if (filtered.isEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                            child: Text(
                              trimmedQuery.isEmpty
                                  ? 'Belum ada riwayat pencarian.'
                                  : 'Tidak ada riwayat yang cocok.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        else
                          Flexible(
                            child: ListView.builder(
                              shrinkWrap: true,
                              padding: const EdgeInsets.only(bottom: 10),
                              itemCount: filtered.length,
                              itemBuilder: (ctx, index) {
                                final item = filtered[index];
                                return ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.history_rounded,
                                    color: colorScheme.onSurfaceVariant,
                                    size: 20,
                                  ),
                                  title: Text(
                                    item,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Isi ke kolom cari',
                                        icon: const Icon(
                                          Icons.north_west_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () {
                                          _searchController.text = item;
                                          _searchController.selection =
                                              TextSelection.collapsed(
                                                offset: item.length,
                                              );
                                          setState(() => _query = item);
                                          _overlayEntry?.markNeedsBuild();
                                        },
                                      ),
                                      IconButton(
                                        tooltip: 'Hapus',
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                        ),
                                        onPressed: () => unawaited(
                                          _removeHistoryItem(item),
                                        ),
                                      ),
                                    ],
                                  ),
                                  onTap: () => unawaited(_submitQuery(item)),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return CompositedTransformTarget(
      link: _layerLink,
      child: AppBar(
        leading: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          transitionBuilder: (child, anim) =>
              ScaleTransition(scale: anim, child: child),
          child: _isSearching
              ? IconButton(
                  key: const ValueKey('back_search'),
                  icon: const Icon(Icons.arrow_back_rounded),
                  tooltip: 'Tutup pencarian',
                  onPressed: () => unawaited(_closeSearch()),
                )
              : Builder(
                  key: const ValueKey('open_drawer'),
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu_rounded),
                    tooltip: 'Menu',
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                ),
        ),
        titleSpacing: _isSearching ? 0 : null,
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 240),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.08, 0),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: _isSearching
              ? Padding(
                  key: const ValueKey('search_input'),
                  padding: const EdgeInsets.only(right: 12),
                  child: SizedBox(
                    height: 40,
                    child: TextField(
                      controller: _searchController,
                      focusNode: _focusNode,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) {
                        setState(() => _query = value);
                        _overlayEntry?.markNeedsBuild();
                      },
                      onSubmitted: (value) => unawaited(_submitQuery(value)),
                      decoration: InputDecoration(
                        hintText: 'Cari produk atau toko...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: 'Bersihkan',
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                  _overlayEntry?.markNeedsBuild();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.6),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 0,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                )
              : const Text('Home', key: ValueKey('home_title')),
        ),
        actions: _isSearching
            ? [
                if (_query.trim().isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.arrow_forward_rounded),
                    tooltip: 'Cari',
                    onPressed: () => unawaited(_submitQuery(_query)),
                  ),
              ]
            : [
                IconButton(
                  icon: const Icon(Icons.search_rounded),
                  tooltip: 'Cari',
                  onPressed: _openSearch,
                ),
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Notifikasi',
                  onPressed:
                      widget.onNotification ??
                      () => AppNavigation.pushToNotification(context),
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                  tooltip: 'Chat',
                  onPressed: () => AppNavigation.pushTochating(context),
                ),
                Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu_open_rounded),
                    tooltip: 'Pengaturan & Profil',
                    onPressed: () => Scaffold.of(ctx).openEndDrawer(),
                  ),
                ),
              ],
      ),
    );
  }
}
