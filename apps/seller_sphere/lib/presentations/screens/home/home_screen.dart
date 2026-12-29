import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_services/shared_services.dart';

import 'data/home_data.dart';
import 'widgets/home_appbar.dart';
import 'widgets/home_body.dart';
import 'widgets/home_end_drawer.dart';
import 'widgets/home_main_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late List<SellerProduct> _products;
  late List<SellerNotificationItem> _notifications;

  String _selectedCategory = 'Semua';
  String _stockFilter = 'all'; // 'all' | 'low' | 'out'
  String _searchQuery = '';
  final bool _showSearchBar = false;
  String? _lastPromptedNoShopUid;
  bool _isForcingLogout = false;

  @override
  void initState() {
    super.initState();
    _products = List<SellerProduct>.from(HomeData.initialProducts);
    _notifications = List<SellerNotificationItem>.from(HomeData.notifications);
    SellerRoleGuard.instance.addListener(_checkMissingShopIdPrompt);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkMissingShopIdPrompt();
    });
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_checkMissingShopIdPrompt);
    super.dispose();
  }

  void _checkMissingShopIdPrompt() {
    if (!mounted || _isForcingLogout) return;
    final guard = SellerRoleGuard.instance;
    final session = guard.session;

    if (!session.isAuthenticated || guard.isSyncing || session.hasValidShopId) {
      if (!session.isAuthenticated || session.hasValidShopId) {
        _lastPromptedNoShopUid = null;
      }
      return;
    }

    final uid = session.uid?.trim() ?? '';
    if (uid.isEmpty || _lastPromptedNoShopUid == uid) return;
    _lastPromptedNoShopUid = uid;
    _isForcingLogout = true;

    unawaited(_forceLogoutNoShop());
  }

  Future<void> _forceLogoutNoShop() async {
    final messenger = mounted ? ScaffoldMessenger.maybeOf(context) : null;
    final router = mounted ? GoRouter.of(context) : null;

    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    matrixSessionAuth.signOutSession();
    SellerRoleGuard.instance.clearSession();

    if (mounted) {
      setState(() => _isForcingLogout = false);
    } else {
      _isForcingLogout = false;
    }

    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Anda belum memiliki toko.'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'Daftar Toko',
            onPressed: () => router?.push(AppRoutes.shopRegistration),
          ),
        ),
      );
    router?.go(AppRoutes.home);
  }

  int get _unreadCount => _notifications.where((item) => item.isUnread).length;

  List<SellerProduct> get _visibleProducts {
    return _products.where((product) {
      switch (_stockFilter) {
        case 'low':
          return product.stock > 0 && product.stock <= 5;
        case 'out':
          return product.stock == 0;
        case 'all':
        default:
          return true;
      }
    }).toList();
  }

  void _markAllNotificationsRead() {
    setState(() {
      _notifications = _notifications
          .map(
            (n) => SellerNotificationItem(
              id: n.id,
              title: n.title,
              subtitle: n.subtitle,
              timeAgo: n.timeAgo,
              isUnread: false,
            ),
          )
          .toList();
    });
  }

  void _toggleProductActive(SellerProduct product, bool isActive) {
    setState(() {
      final index = _products.indexWhere((p) => p.id == product.id);
      if (index == -1) return;
      _products[index] = SellerProduct(
        id: product.id,
        name: product.name,
        category: product.category,
        price: product.price,
        stock: product.stock,
        sold: product.sold,
        isActive: isActive,
        imageUrl: product.imageUrl,
      );
    });
  }

  Future<void> _openProductForm({SellerProduct? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.price.toString() : '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toString() : '10',
    );

    final availableCategories = HomeData.categories
        .where((c) => c != 'Semua')
        .toList();
    String selectedCat =
        existing?.category ??
        (availableCategories.isNotEmpty ? availableCategories.first : 'Umum');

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
                    existing == null ? 'Tambah Produk' : 'Edit Produk',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Produk',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: availableCategories.contains(selectedCat)
                        ? selectedCat
                        : availableCategories.first,
                    decoration: const InputDecoration(
                      labelText: 'Kategori',
                      border: OutlineInputBorder(),
                    ),
                    items: availableCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => selectedCat = val);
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
                  const SizedBox(height: 14),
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
    final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
    final stock = int.tryParse(stockCtrl.text.trim()) ?? 0;
    if (name.isEmpty) return;

    setState(() {
      if (existing == null) {
        final nextId =
            'PRD-${(_products.length + 1).toString().padLeft(3, '0')}';
        _products.insert(
          0,
          SellerProduct(
            id: nextId,
            name: name,
            category: selectedCat,
            price: price,
            stock: stock,
            sold: 0,
            isActive: stock > 0,
          ),
        );
      } else {
        final idx = _products.indexWhere((p) => p.id == existing.id);
        if (idx != -1) {
          _products[idx] = SellerProduct(
            id: existing.id,
            name: name,
            category: selectedCat,
            price: price,
            stock: stock,
            sold: existing.sold,
            isActive: existing.isActive,
            imageUrl: existing.imageUrl,
          );
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: HomeAppBar(
        unreadChats: 2,
        unreadNotifications: _unreadCount,
        onOpenChats: () => AppNavigation.pushTochating(context),
        onOpenNotifications: () => AppNavigation.pushToNotification(context),
      ),
      drawerEnableOpenDragGesture: false,
      drawer: HomeMainDrawer(
        currentUid: '',
        onOpenCompanyProfile: () => AppNavigation.pushToCompanyProfile(context),
        onLogout: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi Seller Sphere ditutup.')),
          );
        },
      ),
      endDrawerEnableOpenDragGesture: false,
      endDrawer: HomeEndDrawer(
        notifications: _notifications,
        onOpenUserProfile: () => AppNavigation.pushToUserProfile(context),
        onMarkAllRead: _markAllNotificationsRead,
        onQuickFilterStock: (mode) {
          setState(() => _stockFilter = mode);
        },
      ),
      body: HomeBody(
        products: _visibleProducts,
        selectedCategory: _selectedCategory,
        searchQuery: _searchQuery,
        showSearchBar: _showSearchBar,
        onCategoryChanged: (category) {
          setState(() => _selectedCategory = category);
        },
        onSearchChanged: (query) {
          setState(() => _searchQuery = query);
        },
        onToggleProductActive: _toggleProductActive,
        onEditProduct: (product) => _openProductForm(existing: product),
      ),
    );
  }
}
