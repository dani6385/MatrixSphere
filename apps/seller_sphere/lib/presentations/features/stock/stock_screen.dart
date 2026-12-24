import 'package:flutter/material.dart';
import 'data/stock_data.dart';
import 'widgets/stock_appbar.dart';
import 'widgets/stock_body.dart';
import 'widgets/stock_end_drawer.dart';
import 'widgets/stock_main_drawer.dart';

class StockScreen extends StatefulWidget {
  final VoidCallback? onOpenCompanyProfile;
  final ValueChanged<String>? onSelectRoute;
  final String? bannerUrl;
  final String? logoUrl;

  const StockScreen({
    super.key,
    this.onOpenCompanyProfile,
    this.onSelectRoute,
    this.bannerUrl,
    this.logoUrl,
  });

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  late List<StockProductItem> _items;
  late List<StockMovementLog> _logs;

  String _selectedCategory = 'Semua';
  StockStatusFilter _statusFilter = StockStatusFilter.all;
  StockSortBy _sortBy = StockSortBy.lowestStock;

  String _searchQuery = '';
  bool _showSearchBar = false;

  @override
  void initState() {
    super.initState();
    _items = List<StockProductItem>.from(StockData.initialItems);
    _logs = List<StockMovementLog>.from(StockData.initialLogs);
  }

  int get _totalAvailable =>
      _items.fold<int>(0, (sum, item) => sum + item.availableStock);

  int get _totalReserved =>
      _items.fold<int>(0, (sum, item) => sum + item.reservedStock);

  int get _lowStockCount => _items.where((item) => item.isLowStock).length;

  int get _outOfStockCount => _items.where((item) => item.isOutOfStock).length;

  int get _alertCount => _lowStockCount + _outOfStockCount;

  int get _activeFilterCount {
    int count = 0;
    if (_statusFilter != StockStatusFilter.all) count++;
    if (_sortBy != StockSortBy.lowestStock) count++;
    return count;
  }

  List<StockProductItem> get _filteredItems {
    final query = _searchQuery.trim().toLowerCase();

    final list = _items.where((item) {
      final matchCategory =
          _selectedCategory == 'Semua' || item.category == _selectedCategory;

      final matchQuery = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.sku.toLowerCase().contains(query) ||
          item.rackLocation.toLowerCase().contains(query);

      final matchStatus = switch (_statusFilter) {
        StockStatusFilter.all => true,
        StockStatusFilter.healthy =>
          !item.isOutOfStock && !item.isLowStock && !item.isOverstock,
        StockStatusFilter.lowStock => item.isLowStock,
        StockStatusFilter.outOfStock => item.isOutOfStock,
        StockStatusFilter.overstock => item.isOverstock,
      };

      return matchCategory && matchQuery && matchStatus;
    }).toList();

    switch (_sortBy) {
      case StockSortBy.lowestStock:
        list.sort((a, b) => a.availableStock.compareTo(b.availableStock));
      case StockSortBy.highestStock:
        list.sort((a, b) => b.availableStock.compareTo(a.availableStock));
      case StockSortBy.skuAsc:
        list.sort((a, b) => a.sku.compareTo(b.sku));
      case StockSortBy.recentlyUpdated:
        list.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    }

    return list;
  }

  void _toggleSearch() {
    setState(() {
      _showSearchBar = !_showSearchBar;
      if (!_showSearchBar) _searchQuery = '';
    });
  }

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'Semua';
      _statusFilter = StockStatusFilter.all;
      _sortBy = StockSortBy.lowestStock;
    });
  }

  void _applyStockChange(
    StockProductItem item, {
    required int newStock,
    required StockChangeReason reason,
    String? note,
  }) {
    final clampedStock = newStock.clamp(0, 999999);
    final delta = clampedStock - item.availableStock;
    if (delta == 0) return;

    final now = DateTime.now();

    setState(() {
      final idx = _items.indexWhere((e) => e.id == item.id);
      if (idx != -1) {
        _items[idx] = item.copyWith(
          availableStock: clampedStock,
          lastUpdated: now,
        );
      }

      _logs.insert(
        0,
        StockMovementLog(
          id: 'LOG-${_logs.length + 1}',
          sku: item.sku,
          productName: item.name,
          delta: delta,
          afterStock: clampedStock,
          reason: reason,
          timestamp: now,
          note: (note == null || note.trim().isEmpty) ? null : note.trim(),
        ),
      );
    });
  }

  void _quickAdjust(StockProductItem item, int delta) {
    final reason =
        delta >= 0 ? StockChangeReason.restock : StockChangeReason.adjustment;
    _applyStockChange(
      item,
      newStock: item.availableStock + delta,
      reason: reason,
      note: 'Penyesuaian cepat (${delta >= 0 ? '+' : ''}$delta)',
    );
  }

  Future<void> _openOpnameModal({StockProductItem? target}) async {
    if (_items.isEmpty) return;

    StockProductItem selectedItem = target ?? _items.first;
    final stockCtrl = TextEditingController(
      text: selectedItem.availableStock.toString(),
    );
    final noteCtrl = TextEditingController();
    StockChangeReason reason = StockChangeReason.adjustment;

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
                    target == null ? 'Restock / Opname Cepat' : 'Opname Stok',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<StockProductItem>(
                    initialValue: selectedItem,
                    decoration: const InputDecoration(
                      labelText: 'Produk / SKU',
                      border: OutlineInputBorder(),
                    ),
                    items: _items
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(
                              '${item.sku} • ${item.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (item) {
                      if (item == null) return;
                      setModalState(() {
                        selectedItem = item;
                        stockCtrl.text = item.availableStock.toString();
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Stok Fisik Baru',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<StockChangeReason>(
                          initialValue: reason,
                          decoration: const InputDecoration(
                            labelText: 'Alasan',
                            border: OutlineInputBorder(),
                          ),
                          items: StockChangeReason.values
                              .map(
                                (r) => DropdownMenuItem(
                                  value: r,
                                  child: Text(StockData.reasonLabel(r)),
                                ),
                              )
                              .toList(),
                          onChanged: (r) {
                            if (r != null) setModalState(() => reason = r);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheetContext, true),
                    child: const Text('Simpan Opname'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (saved != true) return;

    final newStock = int.tryParse(stockCtrl.text.trim());
    if (newStock == null) return;

    _applyStockChange(
      selectedItem,
      newStock: newStock,
      reason: reason,
      note: noteCtrl.text,
    );
  }

  void _handleSelectRoute(String route) {
    if (route == 'stock') return;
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
      appBar: StockAppBar(
        totalSku: _items.length,
        alertCount: _alertCount,
        activeFilterCount: _activeFilterCount,
        isSearching: _showSearchBar,
        onToggleSearch: _toggleSearch,
        onQuickRestock: () => _openOpnameModal(),
      ),
      drawer: StockMainDrawer(
        activeRoute: 'stock',
        bannerUrl: widget.bannerUrl,
        logoUrl: widget.logoUrl,
        onSelectRoute: _handleSelectRoute,
        onOpenCompanyProfile: widget.onOpenCompanyProfile,
      ),
      endDrawer: StockEndDrawer(
        statusFilter: _statusFilter,
        sortBy: _sortBy,
        recentLogs: _logs,
        onStatusFilterChanged: (filter) =>
            setState(() => _statusFilter = filter),
        onSortByChanged: (sort) => setState(() => _sortBy = sort),
        onResetFilters: _resetFilters,
      ),
      body: StockBody(
        items: visibleItems,
        totalAvailable: _totalAvailable,
        totalReserved: _totalReserved,
        lowStockCount: _lowStockCount,
        outOfStockCount: _outOfStockCount,
        selectedCategory: _selectedCategory,
        searchQuery: _searchQuery,
        showSearchBar: _showSearchBar,
        onCategoryChanged: (cat) => setState(() => _selectedCategory = cat),
        onSearchChanged: (q) => setState(() => _searchQuery = q),
        onQuickAdjust: _quickAdjust,
        onOpenOpname: (item) => _openOpnameModal(target: item),
      ),
    );
  }
}
