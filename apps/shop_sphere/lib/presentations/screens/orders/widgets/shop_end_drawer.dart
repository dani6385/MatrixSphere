// D:\matrixsphere\apps\shop_sphere\lib\presentations\screens\orders\widgets\order_end_drawer.dart
import 'package:flutter/material.dart';
import 'package:shop_sphere/presentations/screens/orders/widgets/shop_body.dart';

enum OrderSortOption {
  newest('Terbaru'),
  oldest('Terlama'),
  highestTotal('Nominal Tertinggi'),
  lowestTotal('Nominal Terendah');

  final String label;
  const OrderSortOption(this.label);
}

class OrderEndDrawer extends StatefulWidget {
  final ShopOrderStatus? initialStatus;
  final OrderSortOption initialSort;
  final String initialQuery;
  final void Function({
    required ShopOrderStatus? status,
    required OrderSortOption sort,
    required String query,
  })?
  onApply;
  final VoidCallback? onReset;

  const OrderEndDrawer({
    super.key,
    this.initialStatus,
    this.initialSort = OrderSortOption.newest,
    this.initialQuery = '',
    this.onApply,
    this.onReset,
  });

  @override
  State<OrderEndDrawer> createState() => _OrderEndDrawerState();
}

class _OrderEndDrawerState extends State<OrderEndDrawer> {
  late ShopOrderStatus? _status;
  late OrderSortOption _sort;
  late final TextEditingController _queryController;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _sort = widget.initialSort;
    _queryController = TextEditingController(text: widget.initialQuery);
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                const Icon(Icons.tune),
                const SizedBox(width: 8),
                Text(
                  'Filter & Urutkan',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Cari Kode / Toko / Resi',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _queryController,
              decoration: const InputDecoration(
                hintText: 'Contoh: INV-2026 atau JNE...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Status Pesanan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: _status == null,
                  onSelected: (_) => setState(() => _status = null),
                ),
                for (final st in ShopOrderStatus.values)
                  ChoiceChip(
                    label: Text(st.shortLabel),
                    selected: _status == st,
                    onSelected: (_) => setState(() => _status = st),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Urutan',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<OrderSortOption>(
              groupValue: _sort,
              onChanged: (OrderSortOption? val) {
                if (val != null) setState(() => _sort = val);
              },
              child: Column(
                children: [
                  for (final opt in OrderSortOption.values)
                    RadioListTile<OrderSortOption>(
                      contentPadding: EdgeInsets.zero,
                      title: Text(opt.label),
                      value: opt,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                widget.onApply?.call(
                  status: _status,
                  sort: _sort,
                  query: _queryController.text.trim(),
                );
                Navigator.pop(context);
              },
              child: const Text('Terapkan Filter'),
            ),
            if (widget.onReset != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  _queryController.clear();
                  setState(() {
                    _status = null;
                    _sort = OrderSortOption.newest;
                  });
                  widget.onReset?.call();
                  Navigator.pop(context);
                },
                child: const Text('Reset Filter'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
