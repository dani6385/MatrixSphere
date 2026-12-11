// matrixsphere/apps/shop_sphere/lib/peresentation/screens/home/shop_body.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopBody extends StatefulWidget {
  const ShopBody({super.key});

  @override
  State<ShopBody> createState() => _ShopBodyState();
}

class _ShopBodyState extends State<ShopBody> {
  String? _lastReportedErrorKey;

  void _reportShopErrorOnce(Object error, StackTrace? stackTrace) {
    final String errorKey =
        '${error.toString()}|${stackTrace?.toString() ?? ''}';
    if (_lastReportedErrorKey == errorKey) return;
    _lastReportedErrorKey = errorKey;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        AppTelemetryService.instance.recordCrash(
          app: MatrixAppSource.shopSphere,
          error: error,
          stackTrace: stackTrace,
          reason: 'ShopBody.watchShops_error',
          fatal: false,
          extra: {'path': 'shops'},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: rtdbService.watchList<Map<String, dynamic>>(
        'shops',
        fromMap: (json, key) => <String, dynamic>{...json, 'id': key},
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          final Object errorObj = snapshot.error!;
          final StackTrace? stackObj = snapshot.stackTrace;
          _reportShopErrorOnce(errorObj, snapshot.stackTrace);

          unawaited(
            AppTelemetryService.instance.recordCrash(
              app: MatrixAppSource.shopSphere,
              error: errorObj,
              stackTrace: stackObj,
              reason: 'ShopBody.watchShops_permission_denied',
              fatal: false,
              extra: {'path': 'shops'},
            ),
          );
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Gagal memuat data toko: ${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        // Reset penanda error ketika data normal kembali masuk
        if (snapshot.hasData) {
          _lastReportedErrorKey = null;
        }
        final shops = (snapshot.data ?? const <Map<String, dynamic>>[])
            .where((shop) => shop['isActive'] != false)
            .toList();

        if (shops.isEmpty) {
          return const Center(child: Text('Belum ada toko aktif tersedia.'));
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: shops.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final shop = shops[index];
            final shopName =
                shop['shopName']?.toString().trim().isNotEmpty == true
                ? shop['shopName'].toString().trim()
                : 'Toko Tanpa Nama';
            final address = shop['address']?.toString().trim() ?? '-';
            final bannerUrl = shop['bannerUrl']?.toString().trim() ?? '';
            final photoUrl = shop['photoUrl']?.toString().trim() ?? '';

            return Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (bannerUrl.isNotEmpty)
                    Image.network(
                      bannerUrl,
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundImage: photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl.isEmpty
                          ? const Icon(Icons.storefront_outlined)
                          : null,
                    ),
                    title: Text(
                      shopName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(address),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // Arahkan ke halaman detail toko memakai shop['id'] / shop['shopId']
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
