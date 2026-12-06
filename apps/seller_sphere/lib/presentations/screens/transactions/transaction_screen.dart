import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:seller_sphere/navigations/app_extractor.dart';
import 'package:shared_ui/shared_ui.dart';
import '../../../data/transaction_rtdb_datasource.dart';
import '../../../logic/cubit/transaction_cubit.dart';
import '../../../logic/cubit/transaction_state.dart';
import 'widgets/transaction_body.dart';
import 'widgets/transaction_drawer.dart';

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

  const _TransactionView({required this.sellerId, this.onOpenSettings});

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
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => ProductScreen(sellerId: widget.sellerId),
      ),
    );
  }

  Future<void> _openScanDialog() async {
    final scannedCode = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const BarcodeScanPage()),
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
          drawer: TransactionDrawer(
            sellerId: widget.sellerId,
            onOpenSettings: widget.onOpenSettings,
            onOpenProductScreen: _openProductScreen,
          ),
          body: TransactionBody(
            tabController: _tabController,
            searchController: _searchController,
            state: state,
            formatCurrency: _formatCurrency,
            onScanPressed: _openScanDialog,
          ),
        );
      },
    );
  }
}