import 'package:flutter/material.dart';

import 'data/catalog_data.dart';
import 'widgets/catalog_appbar.dart';
import 'widgets/catalog_body.dart';
import 'widgets/catalog_end_drawer.dart';
import 'widgets/catalog_main_drawer.dart';

class CatalogScreen extends StatefulWidget {
  final VoidCallback? onOpenCompanyProfile;
  final ValueChanged<String>? onSelectRoute;

  const CatalogScreen({
    super.key,
    this.onOpenCompanyProfile,
    this.onSelectRoute,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late List<CatalogItem> _items;

  String _selectedCategory = 'Semua';
  CatalogStockFilter _stockFilter = CatalogStockFilter.all;
  CatalogSortBy _sortBy = CatalogSortBy.newest;

  String _searchQuery = '';
  bool _showSearchBar = false;
  bool _isGridView = false;
  bool _isSelectionMode = false;
  final Set<String> _selectedIds = <String>{};

  @override
  void initState() {
    super.initState();
    _items = List<CatalogItem>.from(CatalogData.initialItems);
  }

  int get _activeCount => _items.where((e) => e.isActive && !e.isDraft).length;
  int get _lowStockCount =>
      _items.where((e) => e.stock > 0 && e.stock <= 5).length;
  int get _outOfStockCount => _items.where((e) => e.stock == 0).length;
  int get _draftCount => _items.where((e) => e.isDraft).length;

  int get _activeFilterCount {
    int count = 0;
    if (_stockFilter != CatalogStockFilter.all) count++;
    if (_sortBy != CatalogSortBy.newest) count++;
    return count;
  }

  List<CatalogItem> get _filteredItems {
    final query = _searchQuery.trim().toLowerCase();

    final list = _items.where((item) {
      final matchCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;

      final matchQuery = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query);

      final matchStock = switch (_stockFilter) {
        CatalogStockFilter.all => true,
        CatalogStockFilter.active => item.isActive && !item.isDraft,
        CatalogStockFilter.lowStock => item.stock > 0 && item.stock <= 5,
        CatalogStockFilter.outOfStock => item.stock == 0,
        CatalogStockFilter.draft => item.isDraft,
      };

      return matchCategory && matchQuery && matchStock;
    }).toList();

    switch (_sortBy) {
      case CatalogSortBy.newest:
        break;
      case CatalogSortBy.priceAsc:
        list.sort((a, b) => a.price.compareTo(b.price));
      case CatalogSortBy.priceDesc:
        list.sort((a, b) => b.price.compareTo(a.price));
      case CatalogSortBy.stockAsc:
        list.sort((a, b) => a.stock.compareTo(b.stock));
      case CatalogSortBy.bestSeller:
        list.sort((a, b) => b.sold.compareTo(a.sold));
    }

    return list;
  }

  void _toggleSearch() {
    setState(() {
      _showSearchBar = !_showSearchBar;
      if (!_showSearchBar) _searchQuery = '';
    });
  }

  void _toggleSelectionMode() {
    setState(() {
      _isSelectionMode = !_isSelectionMode;
      if (!_isSelectionMode) _selectedIds.clear();
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  void _toggleSelectItem(String id) {
    setState(() {
      if (!_selectedIds.add(id)) {
        _selectedIds.remove(id);
      }
    });
  }

  void _toggleItemActive(CatalogItem item, bool isActive) {
    setState(() {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx == -1) return;
      _items[idx] = item.copyWith(
        isActive: isActive,
        isDraft: isActive ? false : item.isDraft,
      );
    });
  }

  void _adjustStock(CatalogItem item, int delta) {
    setState(() {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx == -1) return;
      final nextStock = (item.stock + delta).clamp(0, 999999);
      _items[idx] = item.copyWith(
        stock: nextStock,
        isActive: nextStock == 0 ? false : item.isActive,
      );
    });
  }

  void _bulkSetActive(bool isActive) {
    if (_selectedIds.isEmpty) return;
    setState(() {
      _items = _items.map((item) {
        if (!_selectedIds.contains(item.id)) return item;
        return item.copyWith(
          isActive: isActive,
          isDraft: isActive ? false : item.isDraft,
        );
      }).toList();
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  void _resetFilters() {
    setState(() {
      _stockFilter = CatalogStockFilter.all;
      _sortBy = CatalogSortBy.newest;
      _selectedCategory = 'Semua';
    });
  }

  Future<void> _openProductForm({CatalogItem? existing}) async {
    final skuCtrl = TextEditingController(text: existing?.sku ?? '');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toString() : '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toString() : '10',
    );

    final categories =
        CatalogData.categories.where((c) => c != 'Semua').toList();
    String selectedCategory = existing?.category ??
        (categories.isNotEmpty ? categories.first : 'Umum');
    bool isDraft = existing?.isDraft ?? false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    existing == null ? 'Tambah SKU Katalog' : 'Edit SKU Katalog',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: skuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SKU (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: categories.contains(selectedCategory)
                        ? selectedCategory
                        : categories.first,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => selectedCategory = val);
                      }
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Harga (IDR)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stok',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Simpan sebagai Draft'),
                    value: isDraft,
                    onChanged: (val) => setModalState(() => isDraft = val),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: const Text('Simpan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (saved != true) return;

    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;

    final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
    final stock = (int.tryParse(stockCtrl.text.trim()) ?? 0).clamp(0, 999999);
    final skuRaw = skuCtrl.text.trim();

    setState(() {
      if (existing == null) {
        final seq = (_items.length + 1).toString().padLeft(3, '0');
        _items.insert(
          0,
          CatalogItem(
            id: 'CAT-$seq',
            sku: skuRaw.isEmpty ? 'SKU-$seq' : skuRaw,
            name: name,
            category: selectedCategory,
            price: price,
            stock: stock,
            sold: 0,
            isActive: !isDraft && stock > 0,
            isDraft: isDraft,
          ),
        );
      } else {
        final idx = _items.indexWhere((e) => e.id == existing.id);
        if (idx != -1) {
          _items[idx] = existing.copyWith(
            sku: skuRaw.isEmpty ? existing.sku : skuRaw,
            name: name,
            category: selectedCategory,
            price: price,
            stock: stock,
            isDraft: isDraft,
            isActive: isDraft ? false : (stock > 0 ? existing.isActive : false),
          );
        }
      }
    });
  }

  void _handleSelectRoute(String route) {
    if (route == 'catalog') return;
    if (widget.onSelectRoute != null) {
      widget.onSelectRoute!(route);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Navigasi ke modul: $route')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _filteredItems;

    return Scaffold(
      appBar: CatalogAppBar(
        totalCount: _items.length,
        selectedCount: _selectedIds.length,
        isSearching: _showSearchBar,
        isSelectionMode: _isSelectionMode,
        activeFilterCount: _activeFilterCount,
        onToggleSearch: _toggleSearch,
        onToggleSelectionMode: _toggleSelectionMode,
        onAddProduct: () => _openProductForm(),
        onClearSelection: _clearSelection,
      ),
      drawer: CatalogMainDrawer(
        activeRoute: 'catalog',
        onSelectRoute: _handleSelectRoute,
        onOpenCompanyProfile: widget.onOpenCompanyProfile,
      ),
      endDrawer: CatalogEndDrawer(
        stockFilter: _stockFilter,
        sortBy: _sortBy,
        onStockFilterChanged: (filter) => setState(() => _stockFilter = filter),
        onSortByChanged: (sort) => setState(() => _sortBy = sort),
        onResetFilters: _resetFilters,
      ),
      body: CatalogBody(
        items: visibleItems,
        activeCount: _activeCount,
        lowStockCount: _lowStockCount,
        outOfStockCount: _outOfStockCount,
        draftCount: _draftCount,
        selectedCategory: _selectedCategory,
        searchQuery: _searchQuery,
        showSearchBar: _showSearchBar,
        isGridView: _isGridView,
        isSelectionMode: _isSelectionMode,
        selectedIds: _selectedIds,
        onCategoryChanged: (cat) => setState(() => _selectedCategory = cat),
        onSearchChanged: (q) => setState(() => _searchQuery = q),
        onToggleViewMode: (grid) => setState(() => _isGridView = grid),
        onToggleSelectItem: _toggleSelectItem,
        onToggleActive: _toggleItemActive,
        onAdjustStock: _adjustStock,
        onEditItem: (item) => _openProductForm(existing: item),
        onBulkActivate: () => _bulkSetActive(true),
        onBulkDeactivate: () => _bulkSetActive(false),
      ),
    );
  }
}
