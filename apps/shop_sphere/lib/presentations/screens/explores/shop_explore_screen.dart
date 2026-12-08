import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class ShopExploreScreen extends StatefulWidget {
  final String userId;

  const ShopExploreScreen({
    super.key,
    required this.userId,
  });

  @override
  State<ShopExploreScreen> createState() => _ShopExploreScreenState();
}

class _ShopExploreScreenState extends State<ShopExploreScreen> {
  static const String _appKey = 'shop_sphere';

  String get _effectiveUserId {
    if (widget.userId.trim().isNotEmpty) return widget.userId.trim();
    return FirebaseAuth.instance.currentUser?.uid ?? '';
  }

  @override
  void initState() {
    super.initState();
    crashlyticsService.setCustomKey('app_name', _appKey);
    crashlyticsService.setCustomKey('screen', 'ShopExploreScreen');
    crashlyticsService.setCustomKey('user_id', _effectiveUserId);
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SizedBox.shrink(),
    );
  }
}