import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'data/topup_data.dart';
import 'widgets/topup_app_bar.dart';
import 'widgets/topup_body.dart';
import 'widgets/topup_end_drawer.dart';
import 'widgets/topup_main_drawer.dart';

class TopupScreen extends StatefulWidget {
  const TopupScreen({super.key});

  @override
  State<TopupScreen> createState() => _TopupScreenState();
}

class _TopupScreenState extends State<TopupScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _customAmountController = TextEditingController();
  final TextEditingController _voucherController = TextEditingController();

  String? _selectedPackageId = TopupDummyData.packages[1].id;
  TopupPaymentMethod _selectedMethod = TopupPaymentMethod.qris;
  int _balanceIdr = TopupDummyData.user.balanceIdr;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _customAmountController.dispose();
    _voucherController.dispose();
    super.dispose();
  }

  int _resolveAmount() {
    final custom = int.tryParse(
      _customAmountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
    );
    if (custom != null && custom > 0) return custom;
    final pkg = TopupDummyData.packages.firstWhere(
      (p) => p.id == _selectedPackageId,
      orElse: () => TopupDummyData.packages.first,
    );
    return pkg.amountIdr;
  }

  Future<void> _handleSubmitTopup() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    try {
      // Hubungkan ke unifiedService / API billing MikroTik di sini
      await Future<void>.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;

      final isVoucher = _selectedMethod == TopupPaymentMethod.voucherMikrotik;
      final amount = _resolveAmount();

      if (!isVoucher) {
        setState(() => _balanceIdr += amount);
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isVoucher
                ? 'Voucher ${_voucherController.text.trim().isEmpty ? "MikroTik" : _voucherController.text.trim()} diproses.'
                : 'Topup ${formatRupiah(amount)} via ${paymentMethodLabel(_selectedMethod)} berhasil diajukan.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProfile = TopupUserDrawer(
      fullName: TopupDummyData.user.fullName,
      email: TopupDummyData.user.email,
      balanceIdr: _balanceIdr,
      roleLabel: TopupDummyData.user.roleLabel,
      bannerUrl: TopupDummyData.user.bannerUrl,
      photoUrl: TopupDummyData.user.photoUrl,
      bannerAsset: TopupDummyData.user.bannerAsset,
      photoAsset: TopupDummyData.user.photoAsset,
    );

    return Scaffold(
      key: _scaffoldKey,
      appBar: TopupAppBar(
        balanceIdr: _balanceIdr,
        isSubmitting: _isSubmitting,
        onOpenMainDrawer: () => _scaffoldKey.currentState?.openDrawer(),
        onOpenEndDrawer: () => _scaffoldKey.currentState?.openEndDrawer(),
        onHistoryTap: () => context.push('/client-connect/topup-history'),
      ),
      drawer: TopupMainDrawer(
        seller: TopupDummyData.seller,
        onNavigate: (route) => context.go(route),
      ),
      endDrawer: TopupEndDrawer(
        user: userProfile,
        onProfileTap: () => context.push('/profile'),
        onSettingsTap: () => context.push('/settings'),
        onLogoutTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sesi keluar belum terhubung')),
          );
        },
      ),
      body: TopupBody(
        packages: TopupDummyData.packages,
        selectedPackageId: _selectedPackageId,
        selectedMethod: _selectedMethod,
        customAmountController: _customAmountController,
        voucherController: _voucherController,
        isSubmitting: _isSubmitting,
        onSelectPackage: (pkg) {
          setState(() {
            _selectedPackageId = pkg.id;
            _customAmountController.clear();
          });
        },
        onSelectMethod: (method) => setState(() => _selectedMethod = method),
        onCustomAmountChanged: (_) => setState(() {}),
        onSubmitTopup: _handleSubmitTopup,
        onRefresh: () async {
          await Future<void>.delayed(const Duration(milliseconds: 400));
        },
      ),
    );
  }
}
