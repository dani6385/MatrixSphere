import 'package:flutter/material.dart';

import 'widgets/voucher_app_bar.dart';
import 'widgets/voucher_body.dart';
import 'widgets/voucher_end_drawer.dart';
import 'widgets/voucher_main_drawer.dart';

class VoucherScreen extends StatelessWidget {
  const VoucherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
  appBar: VoucherAppBar(availableCount: 34, totalCount: 50),
  drawer: VoucherMainDrawer(
    bannerUrl: 'https://example.com/voucher-main-banner.jpg',
    photoUrl: 'https://example.com/voucher-main-photo.jpg',
  ),
  endDrawer: VoucherEndDrawer(
    bannerUrl: 'https://example.com/voucher-end-banner.jpg',
    photoUrl: 'https://example.com/voucher-end-photo.jpg',
  ),
  body: VoucherBody(vouchers: []),
);
  }
}
