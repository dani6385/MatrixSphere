// lib/presentations/screens/transaction_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/transaction_rtdb_datasource.dart';
import '../../../logic/cubit/transaction_cubit.dart';
import '../../../logic/cubit/transaction_state.dart';
import 'package:seller_sphere/navigations/app_extractor.dart';

class TransactionScreen extends StatelessWidget {
  final String sellerId;
  final VoidCallback? onOpenSettings;

  const TransactionScreen({
    super.key,
    required this.sellerId,
    this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => TransactionCubit(
        datasource: TransactionRtdbDatasource(),
        sellerId: sellerId,
      )..startListening(),
      child: _TransactionView(
        sellerId: sellerId,
        onOpenSettings: onOpenSettings,
      ),
    );
  }
}

class _TransactionView extends StatefulWidget {
  final String sellerId;
  final VoidCallback? onOpenSettings;

  const _TransactionView({
    required this.sellerId,
    this.onOpenSettings,
  });

  @override
  State<_TransactionView> createState() => _TransactionViewState();
}

class _TransactionViewState extends State<_TransactionView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openProductScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductScreen(sellerId: widget.sellerId),
      ),
    );
  }

  Future<void> _openScanDialog(TransactionState state) async {
    final scanController = TextEditingController();
    final scannedCode = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Scan Barcode / SKU Produk'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Masukkan/scan kode SKU produk:',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: scanController,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Kode SKU / Barcode',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.qr_code_scanner),
                ),
                onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
              ),
              if (state.catalog.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: state.catalog.take(2).map((p) {
                    return ActionChip(
                      label: Text('Simulasi ${p.sku}'),
                      onPressed: () => Navigator.pop(dialogContext, p.sku),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.pop(dialogContext, scanController.text.trim()),
              icon: const Icon(Icons.check),
              label: const Text('Proses'),
            ),
          ],
        );
      },
    );

    if (!mounted || scannedCode == null || scannedCode.isEmpty) return;
    context.read<TransactionCubit>().addProductByScanCode(scannedCode);
  }

  String _formatCurrency(int amount) {
    final str = amount.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransactionCubit, TransactionState>(
      listener: (context, state) {
        final msg = state.errorMessage ?? state.feedbackMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(msg)));
          context.read<TransactionCubit>().clearMessages();
        }
        if (state.searchQuery.isEmpty && _searchController.text.isNotEmpty) {
          _searchController.clear();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Seller • Transaction & Order'),
            bottom: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(icon: Icon(Icons.point_of_sale), text: 'Transaction'),
                Tab(icon: Icon(Icons.inventory_2_outlined), text: 'Order'),
              ],
            ),
          ),
          drawer: Drawer(
            child: SafeArea(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        const Icon(Icons.storefront, size: 32),
                        const SizedBox(height: 8),
                        const Text(
                          'Menu Seller',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'ID: ${widget.sellerId}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: const Text('Kelola Produk'),
                    onTap: () {
                      Navigator.of(context).pop();
                      _openProductScreen();
                    },
                  ),
                  if (widget.onOpenSettings != null)
                    ListTile(
                      leading: const Icon(Icons.settings_outlined),
                      title: const Text('Pengaturan Aplikasi'),
                      onTap: () {
                        Navigator.of(context).pop();
                        widget.onOpenSettings?.call();
                      },
                    ),
                ],
              ),
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              _buildTransactionTab(context, state),
              _buildOrderTab(state),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTransactionTab(BuildContext context, TransactionState state) {
    final cubit = context.read<TransactionCubit>();
    final products = state.filteredProducts;
    final cartItems = state.cart.values.toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: cubit.updateSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Cari nama produk atau SKU...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              cubit.updateSearchQuery('');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton.tonalIcon(
                  onPressed: () => _openScanDialog(state),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 3,
          child: products.isEmpty
              ? const Center(child: Text('Produk tidak ditemukan.'))
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = products[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      title: Text(
                        item.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('SKU: ${item.sku} • Stok: ${item.stock}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Rp ${_formatCurrency(item.price)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filledTonal(
                            icon: const Icon(Icons.add),
                            onPressed: () => cubit.addProductToCart(item),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const Divider(height: 1, thickness: 1),
        Expanded(
          flex: 2,
          child: Container(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                  child: Text(
                    'Item Transaksi (${cartItems.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                Expanded(
                  child: cartItems.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada produk dipilih. Gunakan pencarian atau Scan.',
                            style: TextStyle(fontSize: 13),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: cartItems.length,
                          itemBuilder: (context, index) {
                            final entry = cartItems[index];
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${entry.product.name} (Rp ${_formatCurrency(entry.subtotal)})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline),
                                      onPressed: () =>
                                          cubit.updateQty(entry.product.id, -1),
                                    ),
                                    Text('${entry.qty}'),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline),
                                      onPressed: () =>
                                          cubit.updateQty(entry.product.id, 1),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Transaksi', style: TextStyle(fontSize: 12)),
                          Text(
                            'Rp ${_formatCurrency(state.totalCartAmount)}',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        onPressed:
                            state.isSubmitting ? null : cubit.submitTransaction,
                        icon: state.isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(
                          state.isSubmitting ? 'Menyimpan...' : 'Simpan Transaksi',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderTab(TransactionState state) {
    if (state.orders.isEmpty) {
      return const Center(child: Text('Belum ada order masuk.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final order = state.orders[index];
        return Card(
          child: ListTile(
            title: Text(
              '${order.orderId} • ${order.buyerName}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text('${order.itemCount} item • Status: ${order.status}'),
            trailing: Text(
              'Rp ${_formatCurrency(order.totalAmount)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        );
      },
    );
  }
}