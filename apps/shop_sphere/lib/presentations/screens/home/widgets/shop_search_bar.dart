import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

class PhotoSearchResult {
  const PhotoSearchResult({
    required this.source,
    required this.filePath,
  });

  /// `'camera'` atau `'gallery'`
  final String source;
  final String filePath;
}

class ShopSearchBar extends StatefulWidget {
  const ShopSearchBar({
    super.key,
    this.initialQuery = '',
    this.recentSearches = const [],
    this.hintText = 'Cari produk, merek, atau toko di Shop Sphere...',
    this.onSearchSubmitted,
    this.onQueryChanged,
    this.onPickPhotoFromCamera,
    this.onPickPhotoFromGallery,
    this.onRemoveRecentSearch,
    this.onClearRecentSearches,
  });

  final String initialQuery;
  final List<String> recentSearches;
  final String hintText;
  final ValueChanged<String>? onSearchSubmitted;
  final ValueChanged<String>? onQueryChanged;

  /// Kembalikan path file hasil `ImagePicker` (atau `null` jika dibatalkan).
  final Future<String?> Function()? onPickPhotoFromCamera;
  final Future<String?> Function()? onPickPhotoFromGallery;

  final ValueChanged<String>? onRemoveRecentSearch;
  final VoidCallback? onClearRecentSearches;

  @override
  State<ShopSearchBar> createState() => _ShopSearchBarState();
}

class _ShopSearchBarState extends State<ShopSearchBar> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isFocused = false;
  bool _isPickingPhoto = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialQuery);
    _focusNode = FocusNode()
      ..addListener(() {
        if (mounted) {
          setState(() => _isFocused = _focusNode.hasFocus);
        }
      });
  }

  @override
  void didUpdateWidget(covariant ShopSearchBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery &&
        widget.initialQuery != _controller.text) {
      _controller.text = widget.initialQuery;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitQuery(String raw) {
    final query = raw.trim();
    if (query.isEmpty) return;
    _focusNode.unfocus();
    widget.onSearchSubmitted?.call(query);
  }

  Future<void> _openPhotoSourceSheet() async {
    if (_isPickingPhoto) return;

    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Cari dengan Foto',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Pilih sumber gambar untuk mencari produk serupa',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil Foto (Kamera)'),
              onTap: () => Navigator.of(sheetContext).pop('camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari Galeri'),
              onTap: () => Navigator.of(sheetContext).pop('gallery'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null || !mounted) return;

    setState(() => _isPickingPhoto = true);
    try {
      String? filePath;
      if (source == 'camera') {
        filePath = await widget.onPickPhotoFromCamera?.call();
      } else {
        filePath = await widget.onPickPhotoFromGallery?.call();
      }

      if (filePath != null && filePath.isNotEmpty && mounted) {
        _focusNode.unfocus();
        // Arahkan ke halaman hasil pencarian visual lewat callback/route di parent
        showCenterSnackBar(
          context,
          'Mencari produk dari foto ($source)...',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final showRecent =
        widget.recentSearches.isNotEmpty &&
        (_isFocused || _controller.text.isEmpty);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: colors.surfaceContainerHighest.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              const SizedBox(width: 12),
              Icon(Icons.search_rounded, color: colors.onSurfaceVariant),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) {
                    setState(() {});
                    widget.onQueryChanged?.call(value);
                  },
                  onSubmitted: _submitQuery,
                  decoration: InputDecoration(
                    hintText: widget.hintText,
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_controller.text.isNotEmpty)
                IconButton(
                  tooltip: 'Hapus teks',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: () {
                    _controller.clear();
                    setState(() {});
                    widget.onQueryChanged?.call('');
                  },
                ),
              _isPickingPhoto
                  ? const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Cari dengan foto',
                      icon: Icon(
                        Icons.camera_alt_outlined,
                        color: colors.primary,
                      ),
                      onPressed: _openPhotoSourceSheet,
                    ),
            ],
          ),
        ),
        if (showRecent) ...[
          const SizedBox(height: 12),
          _RecentSearchesSection(
            items: widget.recentSearches,
            onSelect: (term) {
              _controller.text = term;
              setState(() {});
              _submitQuery(term);
            },
            onRemove: widget.onRemoveRecentSearch,
            onClearAll: widget.onClearRecentSearches,
          ),
        ],
      ],
    );
  }
}

class _RecentSearchesSection extends StatelessWidget {
  const _RecentSearchesSection({
    required this.items,
    required this.onSelect,
    this.onRemove,
    this.onClearAll,
  });

  final List<String> items;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onRemove;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, size: 16, color: theme.hintColor),
                const SizedBox(width: 6),
                Text(
                  'Pencarian Terakhir',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            if (onClearAll != null)
              TextButton(
                onPressed: onClearAll,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text('Hapus Semua'),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((term) {
            return InputChip(
              label: Text(term),
              onPressed: () => onSelect(term),
              onDeleted: onRemove != null ? () => onRemove!(term) : null,
              deleteIconColor: theme.hintColor,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            );
          }).toList(),
        ),
      ],
    );
  }
}
