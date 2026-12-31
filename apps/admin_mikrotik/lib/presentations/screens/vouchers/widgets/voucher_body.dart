import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

enum VoucherFilter { all, unused, active, expired }

/// Model voucher MikroTik yang dipakai di daftar Voucher Admin.
class MikrotikVoucher {
  final String id;
  final String code;
  final String profile;
  final String duration;
  final String price;
  final VoucherFilter status;
  final String? photoUrl;
  final int? priceIdr;
  final String? quotaLabel;
  final String? speedLimit;

  const MikrotikVoucher({
    required this.id,
    required this.code,
    required this.profile,
    required this.duration,
    required this.price,
    required this.status,
    this.photoUrl,
    this.priceIdr,
    this.quotaLabel,
    this.speedLimit,
  });

  /// Mengambil nominal angka IDR dari [priceIdr] atau hasil parsing string [price].
  int get resolvedPriceIdr {
    if (priceIdr != null) return priceIdr!;
    final digits = price.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(digits) ?? 0;
  }
}

/// Payload produk voucher untuk disimpan ke katalog produk Seller Sphere
/// (`products/$shopId/$productId` pada Firebase RTDB).
///
/// Field inti (`id`, `sku`, `name`, `category`, `price`, `stock`, `sold`,
/// `isActive`, `isDraft`, `imageUrl`) diselaraskan dengan `CatalogItem` di
/// `apps/seller_sphere`, ditambah metadata transaksi offline & topup
/// Client Connect.
class SellerVoucherProductPayload {
  final String productId;
  final String shopId;
  final String sku;
  final String name;
  final String category;
  final int price;
  final int stock;
  final int sold;
  final bool isActive;
  final bool isDraft;
  final String? imageUrl;
  final String profile;
  final String duration;
  final String quotaLabel;
  final String speedLimit;
  final bool allowOfflineDirect;
  final bool redeemableInClientConnect;
  final String? sourceVoucherId;
  final String? sourceVoucherCode;

  const SellerVoucherProductPayload({
    required this.productId,
    required this.shopId,
    required this.sku,
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    this.sold = 0,
    this.isActive = true,
    this.isDraft = false,
    this.imageUrl,
    required this.profile,
    required this.duration,
    this.quotaLabel = '',
    this.speedLimit = '',
    this.allowOfflineDirect = true,
    this.redeemableInClientConnect = true,
    this.sourceVoucherId,
    this.sourceVoucherCode,
  });

  /// Path RTDB produk kanonik yang sesuai dengan `database.rules.json`.
  String get rtdbPath => RtdbService.productPath(shopId, productId);

  Map<String, Object?> toRtdbMap() {
    return <String, Object?>{
      'id': productId,
      'shopId': shopId,
      'sku': sku,
      'name': name,
      'category': category,
      'price': price,
      'stock': stock,
      'sold': sold,
      'isActive': isActive,
      'isDraft': isDraft,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      'productType': 'mikrotik_voucher',
      'source': 'admin_mikrotik',
      'fulfillmentChannel': allowOfflineDirect
          ? 'offline_direct_and_online'
          : 'online_only',
      'allowOfflineDirect': allowOfflineDirect,
      'redeemableInClientConnect': redeemableInClientConnect,
      'mikrotik': <String, Object?>{
        'profile': profile,
        'duration': duration,
        if (quotaLabel.isNotEmpty) 'quotaLabel': quotaLabel,
        if (speedLimit.isNotEmpty) 'speedLimit': speedLimit,
        if (sourceVoucherId != null && sourceVoucherId!.isNotEmpty)
          'sourceVoucherId': sourceVoucherId,
        if (sourceVoucherCode != null && sourceVoucherCode!.isNotEmpty)
          'sourceVoucherCode': sourceVoucherCode,
      },
      'createdAt': ServerValue.timestamp,
      'updatedAt': ServerValue.timestamp,
    };
  }
}

class VoucherBody extends StatefulWidget {
  final List<MikrotikVoucher> vouchers;
  final VoucherFilter selectedFilter;
  final bool isSearching;
  final String searchQuery;
  final String defaultShopId;
  final List<String> availableShopIds;
  final ValueChanged<VoucherFilter>? onFilterChanged;
  final ValueChanged<String>? onSearchChanged;
  final ValueChanged<MikrotikVoucher>? onSelectVoucher;
  final Future<void> Function()? onPullRefresh;

  /// Callback kustom saat admin menambah voucher ke produk Seller Sphere.
  /// Jika `null` dan [enableDirectRtdbSync] bernilai `true`, widget akan
  /// langsung menulis ke RTDB `products/$shopId/$productId`.
  final Future<void> Function(SellerVoucherProductPayload payload)?
      onAddVoucherToSeller;

  /// Mengaktifkan penyimpanan langsung ke Firebase RTDB saat
  /// [onAddVoucherToSeller] tidak disediakan.
  final bool enableDirectRtdbSync;

  const VoucherBody({
    super.key,
    required this.vouchers,
    this.selectedFilter = VoucherFilter.all,
    this.isSearching = false,
    this.searchQuery = '',
    this.defaultShopId = 'rumahonline-cianjur',
    this.availableShopIds = const [
      'rumahonline-cianjur',
      'rajapolah-pump-node',
    ],
    this.onFilterChanged,
    this.onSearchChanged,
    this.onSelectVoucher,
    this.onPullRefresh,
    this.onAddVoucherToSeller,
    this.enableDirectRtdbSync = true,
  });

  @override
  State<VoucherBody> createState() => _VoucherBodyState();
}

class _VoucherBodyState extends State<VoucherBody> {
  final Set<String> _syncedVoucherIds = <String>{};

  Future<void> _openAddToSellerSheet({MikrotikVoucher? voucher}) async {
    final readySameProfileCount = voucher == null
        ? 0
        : widget.vouchers
            .where(
              (v) =>
                  v.status == VoucherFilter.unused &&
                  v.profile == voucher.profile,
            )
            .length;

    final result = await showModalBottomSheet<SellerVoucherProductPayload>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => _AddVoucherToSellerSheet(
        defaultShopId: widget.defaultShopId,
        availableShopIds: widget.availableShopIds,
        voucher: voucher,
        suggestedStock: readySameProfileCount > 0 ? readySameProfileCount : 10,
      ),
    );

    if (result == null || !mounted) return;

    try {
      if (widget.onAddVoucherToSeller != null) {
        await widget.onAddVoucherToSeller!(result);
      } else if (widget.enableDirectRtdbSync) {
        await rtdbService.setProduct(
          shopId: result.shopId,
          productId: result.productId,
          productData: result.toRtdbMap(),
        );
      }

      if (!mounted) return;
      if (voucher != null) {
        setState(() => _syncedVoucherIds.add(voucher.id));
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Produk "${result.name}" ditambahkan ke Seller Sphere '
              '(${result.rtdbPath}).',
            ),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Gagal menambah produk ke Seller Sphere: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.vouchers.where((v) {
      final matchesFilter = widget.selectedFilter == VoucherFilter.all ||
          v.status == widget.selectedFilter;
      final q = widget.searchQuery.trim().toLowerCase();
      final matchesQuery = q.isEmpty ||
          v.code.toLowerCase().contains(q) ||
          v.profile.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    final readyCount = widget.vouchers
        .where((v) => v.status == VoucherFilter.unused)
        .length;

    return RefreshIndicator(
      onRefresh: widget.onPullRefresh ?? () async {},
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          110 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          if (widget.isSearching) ...[
            TextField(
              autofocus: true,
              onChanged: widget.onSearchChanged,
              decoration: const InputDecoration(
                hintText: 'Cari kode atau profil voucher...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
          ],

          _SellerProductActionCard(
            readyCount: readyCount,
            syncedCount: _syncedVoucherIds.length,
            onAddOfflineVoucherProduct: () => _openAddToSellerSheet(),
          ),
          const SizedBox(height: 12),

          SegmentedButton<VoucherFilter>(
            segments: const [
              ButtonSegment(value: VoucherFilter.all, label: Text('Semua')),
              ButtonSegment(value: VoucherFilter.unused, label: Text('Ready')),
              ButtonSegment(value: VoucherFilter.active, label: Text('Dipakai')),
              ButtonSegment(value: VoucherFilter.expired, label: Text('Habis')),
            ],
            selected: {widget.selectedFilter},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) widget.onFilterChanged?.call(set.first);
            },
          ),
          const SizedBox(height: 14),

          if (filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: Text('Tidak ada voucher yang cocok.')),
            )
          else
            ...filtered.map((v) {
              final isSynced = _syncedVoucherIds.contains(v.id);
              return Card(
                elevation: 0.5,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  onTap: () => widget.onSelectVoucher?.call(v),
                  leading: CircleAvatar(
                    backgroundImage:
                        (v.photoUrl != null && v.photoUrl!.isNotEmpty)
                            ? NetworkImage(v.photoUrl!)
                            : null,
                    child: (v.photoUrl == null || v.photoUrl!.isEmpty)
                        ? const Icon(Icons.confirmation_number)
                        : null,
                  ),
                  title: Text(
                    v.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                  subtitle: Text(
                    '${v.profile} • ${v.duration} • ${v.price}'
                    '${isSynced ? ' • Di Seller' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (v.status == VoucherFilter.unused)
                        IconButton(
                          tooltip: 'Tambah ke Produk Seller Sphere',
                          icon: Icon(
                            isSynced
                                ? Icons.check_circle_outline
                                : Icons.add_shopping_cart_outlined,
                            size: 20,
                          ),
                          onPressed: () => _openAddToSellerSheet(voucher: v),
                        ),
                      _StatusChip(status: v.status),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _SellerProductActionCard extends StatelessWidget {
  final int readyCount;
  final int syncedCount;
  final VoidCallback onAddOfflineVoucherProduct;

  const _SellerProductActionCard({
    required this.readyCount,
    required this.syncedCount,
    required this.onAddOfflineVoucherProduct,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      elevation: 0,
      color: scheme.primaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.25)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.storefront_outlined, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Produk Voucher Seller Sphere',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (syncedCount > 0)
                  Chip(
                    label: Text(
                      '$syncedCount Sinkron',
                      style: const TextStyle(fontSize: 11),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Tambahkan paket voucher WiFi ($readyCount ready) ke katalog '
              'Seller Sphere agar Client Connect bisa transaksi langsung / '
              'offline maupun topup WiFi.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onAddOfflineVoucherProduct,
                icon: const Icon(Icons.add_business_outlined),
                label: const Text('Tambah Voucher ke Seller Sphere'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddVoucherToSellerSheet extends StatefulWidget {
  final String defaultShopId;
  final List<String> availableShopIds;
  final MikrotikVoucher? voucher;
  final int suggestedStock;

  const _AddVoucherToSellerSheet({
    required this.defaultShopId,
    required this.availableShopIds,
    required this.voucher,
    required this.suggestedStock,
  });

  @override
  State<_AddVoucherToSellerSheet> createState() =>
      _AddVoucherToSellerSheetState();
}

class _AddVoucherToSellerSheetState extends State<_AddVoucherToSellerSheet> {
  static const List<String> _categories = [
    'Voucher WiFi',
    'Topup Internet',
    'Jasa & Modul',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _profileCtrl;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _quotaCtrl;
  late final TextEditingController _speedCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _stockCtrl;

  late String _selectedShopId;
  String _selectedCategory = _categories.first;
  bool _allowOfflineDirect = true;
  bool _redeemableInClientConnect = true;
  bool _saveAsDraft = false;

  @override
  void initState() {
    super.initState();
    final v = widget.voucher;
    final shopOptions = widget.availableShopIds.contains(widget.defaultShopId)
        ? widget.availableShopIds
        : [widget.defaultShopId, ...widget.availableShopIds];
    _selectedShopId = shopOptions.first;

    final profile = v?.profile ?? 'Hotspot-10M';
    final duration = v?.duration ?? '24 Jam';
    final price = v != null && v.resolvedPriceIdr > 0
        ? v.resolvedPriceIdr
        : 10000;

    _nameCtrl = TextEditingController(
      text: v != null
          ? 'Voucher WiFi ${v.profile} (${v.duration})'
          : 'Voucher WiFi Harian 24 Jam',
    );
    _skuCtrl = TextEditingController(
      text: v != null
          ? 'VCH-${_slugCode(v.profile)}-${_slugCode(v.duration)}'
          : 'VCH-WIFI-24J',
    );
    _profileCtrl = TextEditingController(text: profile);
    _durationCtrl = TextEditingController(text: duration);
    _quotaCtrl = TextEditingController(text: v?.quotaLabel ?? '5 GB');
    _speedCtrl = TextEditingController(text: v?.speedLimit ?? '10M/5M');
    _priceCtrl = TextEditingController(text: price.toString());
    _stockCtrl = TextEditingController(text: widget.suggestedStock.toString());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _skuCtrl.dispose();
    _profileCtrl.dispose();
    _durationCtrl.dispose();
    _quotaCtrl.dispose();
    _speedCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    super.dispose();
  }

  String _slugCode(String input) {
    final clean = input
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return clean.isEmpty ? 'WIFI' : clean;
  }

  void _applyPreset({
    required String name,
    required String sku,
    required String profile,
    required String duration,
    required String quota,
    required String speed,
    required int price,
  }) {
    setState(() {
      _nameCtrl.text = name;
      _skuCtrl.text = sku;
      _profileCtrl.text = profile;
      _durationCtrl.text = duration;
      _quotaCtrl.text = quota;
      _speedCtrl.text = speed;
      _priceCtrl.text = price.toString();
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final price = int.parse(_priceCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final stock = int.parse(_stockCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''));
    final skuInput = _skuCtrl.text.trim();
    final sku = skuInput.isEmpty
        ? 'VCH-${_slugCode(_profileCtrl.text)}-${_slugCode(_durationCtrl.text)}'
        : skuInput.toUpperCase();
    final productId =
        'vch_${_slugCode(sku).toLowerCase().replaceAll('-', '_')}_'
        '${DateTime.now().millisecondsSinceEpoch}';

    final payload = SellerVoucherProductPayload(
      productId: productId,
      shopId: _selectedShopId,
      sku: sku,
      name: _nameCtrl.text.trim(),
      category: _selectedCategory,
      price: price,
      stock: stock,
      isActive: !_saveAsDraft && stock > 0,
      isDraft: _saveAsDraft,
      profile: _profileCtrl.text.trim(),
      duration: _durationCtrl.text.trim(),
      quotaLabel: _quotaCtrl.text.trim(),
      speedLimit: _speedCtrl.text.trim(),
      allowOfflineDirect: _allowOfflineDirect,
      redeemableInClientConnect: _redeemableInClientConnect,
      sourceVoucherId: widget.voucher?.id,
      sourceVoucherCode: widget.voucher?.code,
    );

    Navigator.pop(context, payload);
  }

  @override
  Widget build(BuildContext context) {
    final shopOptions = widget.availableShopIds.contains(widget.defaultShopId)
        ? widget.availableShopIds
        : [widget.defaultShopId, ...widget.availableShopIds];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tambah Voucher ke Seller Sphere',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.voucher != null
                    ? 'Sumber voucher: ${widget.voucher!.code}'
                    : 'Untuk transaksi offline / langsung & topup WiFi Client Connect.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 12),

              // Preset cepat yang selaras dengan paket Topup Client Connect
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ActionChip(
                    label: const Text('Harian 5K'),
                    onPressed: () => _applyPreset(
                      name: 'Voucher WiFi Hemat 24 Jam',
                      sku: 'VCH-WIFI-5K-24J',
                      profile: 'Hotspot-5M',
                      duration: '24 Jam',
                      quota: '2 GB',
                      speed: '5M/2M',
                      price: 5000,
                    ),
                  ),
                  ActionChip(
                    label: const Text('Harian 10K'),
                    onPressed: () => _applyPreset(
                      name: 'Voucher WiFi Harian 24 Jam (5 GB)',
                      sku: 'VCH-WIFI-10K-24J',
                      profile: 'Hotspot-10M',
                      duration: '24 Jam',
                      quota: '5 GB',
                      speed: '10M/5M',
                      price: 10000,
                    ),
                  ),
                  ActionChip(
                    label: const Text('Mingguan 25K'),
                    onPressed: () => _applyPreset(
                      name: 'Voucher WiFi Mingguan 7 Hari (20 GB)',
                      sku: 'VCH-WIFI-25K-7H',
                      profile: 'Hotspot-10M',
                      duration: '7 Hari',
                      quota: '20 GB',
                      speed: '10M/5M',
                      price: 25000,
                    ),
                  ),
                  ActionChip(
                    label: const Text('Bulanan 50K'),
                    onPressed: () => _applyPreset(
                      name: 'Voucher WiFi Bulanan 30 Hari (60 GB)',
                      sku: 'VCH-WIFI-50K-30H',
                      profile: 'Hotspot-15M',
                      duration: '30 Hari',
                      quota: '60 GB',
                      speed: '15M/5M',
                      price: 50000,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _selectedShopId,
                decoration: const InputDecoration(
                  labelText: 'Toko / Shop ID Seller Sphere',
                  border: OutlineInputBorder(),
                ),
                items: shopOptions
                    .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedShopId = val);
                },
              ),
              const SizedBox(height: 10),

              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Produk Voucher',
                  border: OutlineInputBorder(),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Nama produk wajib diisi'
                    : null,
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _skuCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'SKU Produk',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: _categories
                          .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedCategory = val);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _profileCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Profil MikroTik',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Profil wajib diisi'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _durationCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Masa Aktif',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty)
                          ? 'Durasi wajib diisi'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quotaCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kuota (opsional)',
                        hintText: 'Contoh: 5 GB / Unlimited',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _speedCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Speed Limit (opsional)',
                        hintText: 'Contoh: 10M/5M',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Harga Jual (IDR)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final n = int.tryParse(
                          (val ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                        );
                        if (n == null || n <= 0) return 'Harga harus > 0';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stok Ready',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        final n = int.tryParse(
                          (val ?? '').replaceAll(RegExp(r'[^0-9]'), ''),
                        );
                        if (n == null || n < 0) return 'Stok tidak valid';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Izinkan Transaksi Offline / Langsung'),
                subtitle: const Text('Tunai di lokasi, cetak struk / QR'),
                value: _allowOfflineDirect,
                onChanged: (val) => setState(() => _allowOfflineDirect = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Bisa Redeem di Client Connect'),
                subtitle: const Text('Topup WiFi lewat kode voucher'),
                value: _redeemableInClientConnect,
                onChanged: (val) =>
                    setState(() => _redeemableInClientConnect = val),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Simpan sebagai Draft'),
                value: _saveAsDraft,
                onChanged: (val) => setState(() => _saveAsDraft = val),
              ),
              const SizedBox(height: 10),

              FilledButton.icon(
                onPressed: _submit,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: const Text('Simpan ke Produk Seller Sphere'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final VoucherFilter status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      VoucherFilter.unused => ('Ready', Colors.green),
      VoucherFilter.active => ('Dipakai', Colors.blue),
      VoucherFilter.expired => ('Habis', Colors.grey),
      VoucherFilter.all => ('All', Colors.teal),
    };

    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      side: BorderSide(color: color.withValues(alpha: 0.5)),
    );
  }
}
