import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:matrix_sphere/presentations/features/company/company_profile_screen.dart';
import 'package:shared_services/shared_services.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shop_sphere/presentations/screens/carts/widgets/shop_body.dart';
import 'package:shop_sphere/services/shop_cart_repository.dart';

import 'data/shop_detail_data.dart';
import 'widgets/shop_detail_appbar.dart';
import 'widgets/shop_detail_body.dart';

/// Halaman detail toko untuk pembeli: menampilkan profil toko dari `shopId/$shopId`,
/// katalog produk real-time dari `products/$shopId`, serta aksi tambah ke keranjang.
class ShopDetailScreen extends StatefulWidget {
  final ShopDetailInfo initialShop;

  const ShopDetailScreen({
    super.key,
    required this.initialShop,
  });

  @override
  State<ShopDetailScreen> createState() => _ShopDetailScreenState();
}

class _ShopDetailScreenState extends State<ShopDetailScreen> {
  final ShopCartRepository _cartRepository = ShopCartRepository();
  final UnifiedService _unifiedService = UnifiedService.instance;
  final TextEditingController _searchController = TextEditingController();

  late ShopDetailInfo _shop;
  late final Stream<Map<String, dynamic>?> _shopStream;
  late final Stream<List<ShopProductItem>> _productsStream;
  StreamSubscription<Map<String, dynamic>?>? _shopSub;
  bool _isAddingToCart = false;

  @override
  void initState() {
    super.initState();
    _shop = widget.initialShop;
    _searchController.addListener(_onSearchChanged);

    _shopStream = rtdbService.watchMap('shopId/${_shop.shopId}');
    _shopSub = _shopStream.listen((raw) {
      if (raw == null || raw.isEmpty || !mounted) return;
      final refreshed = ShopDetailInfo.fromMap(
        <String, dynamic>{
          ...raw,
          if (_shop.distanceKm != null) '_distanceKm': _shop.distanceKm,
        },
        fallbackShopId: _shop.shopId,
      );
      setState(() => _shop = refreshed);
    }, onError: (_) {});

    _productsStream = rtdbService.watchList<ShopProductItem>(
      'products/${_shop.shopId}',
      fromMap: (json, key) => ShopProductItem.fromMap(json, key),
    );

    unawaited(
      _unifiedService
          .logScreenView(
            appKey: MatrixAppSource.shopSphere.key,
            appLabel: MatrixAppSource.shopSphere.label,
            screenName: 'shop_detail_screen',
            screenClass: 'ShopDetailScreen',
          )
          .catchError((_) {}),
    );
  }

  @override
  void dispose() {
    unawaited(_shopSub?.cancel());
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (mounted) setState(() {});
  }

  void _openCompanyProfile() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CompanyProfileScreen(
          companyPath: 'shopId/${_shop.shopId}/company_profile',
          shopId: _shop.shopId,
          appSource: MatrixAppSource.shopSphere,
          canEdit: false,
        ),
      ),
    );
  }

  void _openCart() {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      Navigator.of(context).pop();
      router.go(AppRoutes.cart);
    }
  }

  Future<void> _handleAddToCart(ShopProductItem product) async {
    if (_isAddingToCart) return;
    setState(() => _isAddingToCart = true);

    try {
      final current = await _cartRepository.loadItems();
      final next = List<ShopCartItem>.from(current);
      final existingIndex = next.indexWhere((e) => e.id == product.id);
      if (existingIndex >= 0) {
        final item = next[existingIndex];
        next[existingIndex] = item.copyWith(quantity: item.quantity + 1);
      } else {
        next.add(
          ShopCartItem(
            id: product.id,
            name: product.name,
            shopName: _shop.name,
            price: product.price,
            quantity: 1,
            selected: true,
            imageUrl: product.imageUrl.isNotEmpty ? product.imageUrl : null,
          ),
        );
      }

      await _cartRepository.saveItems(next);
      unawaited(
        _unifiedService
            .logEvent(
              appKey: MatrixAppSource.shopSphere.key,
              appLabel: MatrixAppSource.shopSphere.label,
              eventName: 'shop_detail_add_to_cart',
              params: <String, Object?>{
                'shop_id': _shop.shopId,
                'product_id': product.id,
                'price': product.price,
              },
            )
            .catchError((_) {}),
      );

      if (!mounted) return;
      showCenterSnackBar(
        context,
        '${product.name} ditambahkan ke keranjang.',
      );
    } catch (e, st) {
      unawaited(
        _unifiedService
            .recordCrash(
              app: MatrixAppSource.shopSphere,
              error: e,
              stackTrace: st,
              reason: 'ShopDetailScreen._handleAddToCart_error',
              fatal: false,
              extra: {'shop_id': _shop.shopId, 'product_id': product.id},
            )
            .catchError((_) {}),
      );
      if (!mounted) return;
      showCenterSnackBar(
        context,
        'Gagal menambah ke keranjang: $e',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isAddingToCart = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (_shop.category.isNotEmpty) _shop.category,
      if (_shop.distanceKm != null)
        '${_shop.distanceKm!.toStringAsFixed(1)} km',
    ];

    return Scaffold(
      appBar: ShopDetailAppBar(
        title: _shop.name,
        subtitle: subtitleParts.join(' • '),
        onOpenCompanyProfile: _openCompanyProfile,
        onOpenCart: _openCart,
      ),
      body: StreamBuilder<List<ShopProductItem>>(
        stream: _productsStream,
        builder: (context, snapshot) {
          final isLoading =
              snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData;
          return ShopDetailBody(
            shop: _shop,
            products: snapshot.data ?? const <ShopProductItem>[],
            isLoadingProducts: isLoading,
            productsError: snapshot.hasError
                ? 'Gagal memuat produk: ${snapshot.error}'
                : null,
            isAddingToCart: _isAddingToCart,
            searchController: _searchController,
            onAddToCart: (p) => unawaited(_handleAddToCart(p)),
            onOpenCompanyProfile: _openCompanyProfile,
          );
        },
      ),
    );
  }
}
