import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:seller_sphere/navigations/seller_role_guard.dart';
import 'package:shared_core/shared_core.dart';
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

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DatabaseEvent>? _chatsSub;
  StreamSubscription<DatabaseEvent>? _notificationsSub;
  String? _subscribedUid;
  int _unreadChats = 0;
  int _unreadNotifications = 0;

  String _selectedCategory = 'Semua';
  final String _stockFilter = 'all'; // 'all' | 'low' | 'out'
  String _searchQuery = '';
  final bool _showSearchBar = false;
  String? _lastPromptedNoShopUid;
  bool _isForcingLogout = false;

  @override
  void initState() {
    super.initState();
    _products = List<SellerProduct>.from(HomeData.initialProducts);
    SellerRoleGuard.instance.addListener(_checkMissingShopIdPrompt);
    _bindBadgeStreams(FirebaseAuth.instance.currentUser?.uid);
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      _bindBadgeStreams(user?.uid);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkMissingShopIdPrompt();
    });
  }

  @override
  void dispose() {
    SellerRoleGuard.instance.removeListener(_checkMissingShopIdPrompt);
    unawaited(_authSub?.cancel());
    unawaited(_chatsSub?.cancel());
    unawaited(_notificationsSub?.cancel());
    super.dispose();
  }

  void _bindBadgeStreams(String? rawUid) {
    final uid = rawUid?.trim() ?? '';
    if (_subscribedUid == uid) return;
    _subscribedUid = uid;

    unawaited(_chatsSub?.cancel());
    unawaited(_notificationsSub?.cancel());
    _chatsSub = null;
    _notificationsSub = null;

    if (uid.isEmpty) {
      if (mounted) {
        setState(() {
          _unreadChats = 0;
          _unreadNotifications = 0;
        });
      } else {
        _unreadChats = 0;
        _unreadNotifications = 0;
      }
      return;
    }

    final db = FirebaseDatabase.instance;

    _chatsSub = db.ref('chats/user_chats/$uid').onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        var unread = 0;
        if (raw is Map) {
          for (final value in raw.values) {
            if (value is Map && SafeParse.asInt(value['unreadCount']) > 0) {
              unread++;
            }
          }
        }
        if (!mounted || _subscribedUid != uid || _unreadChats == unread) {
          return;
        }
        setState(() => _unreadChats = unread);
      },
      onError: (_) {
        if (!mounted || _subscribedUid != uid) return;
        setState(() => _unreadChats = 0);
      },
    );

    _notificationsSub = db.ref('notifications/$uid').onValue.listen(
      (event) {
        final raw = event.snapshot.value;
        var unread = 0;
        if (raw is Map) {
          for (final value in raw.values) {
            if (value is! Map) continue;
            final rawIsRead = value['isRead'];
            final rawIsUnread = value['isUnread'];
            final readAtMs = SafeParse.asTimestampMs(value['readAt']);
            final bool isRead = rawIsRead is bool
                ? rawIsRead
                : (rawIsUnread is bool ? !rawIsUnread : readAtMs != null);
            if (!isRead) unread++;
          }
        }
        if (!mounted ||
            _subscribedUid != uid ||
            _unreadNotifications == unread) {
          return;
        }
        setState(() => _unreadNotifications = unread);
      },
      onError: (_) {
        if (!mounted || _subscribedUid != uid) return;
        setState(() => _unreadNotifications = 0);
      },
    );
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
    router?.go(AppRoutes.loginOption);
  }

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
        unreadChats: _unreadChats,
        unreadNotifications: _unreadNotifications,
        onOpenChats: () => AppNavigation.pushTochating(context),
        onOpenNotifications: () => AppNavigation.pushToNotification(context),
      ),
      drawerEnableOpenDragGesture: false,
      drawer: const HomeMainDrawer(
        currentUid: null,
      ),
      endDrawerEnableOpenDragGesture: false,
      endDrawer: HomeEndDrawer(
        onOpenUserProfile: () => AppNavigation.pushToUserProfile(context),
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
