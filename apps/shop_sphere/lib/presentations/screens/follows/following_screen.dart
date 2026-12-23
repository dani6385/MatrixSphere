import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'widgets/following_appbar.dart';
import 'widgets/following_body.dart';
import 'widgets/following_end_drawer.dart';
import 'widgets/following_main_drawer.dart';

class FollowingStoreItem {
  const FollowingStoreItem({
    required this.id,
    required this.name,
    required this.category,
    this.avatarUrl,
    this.isLive = false,
    this.liveTitle,
    this.viewerCount = 0,
    this.newProductsCount = 0,
    this.rating = 4.9,
    this.isFollowing = true,
  });

  final String id;
  final String name;
  final String category;
  final String? avatarUrl;
  final bool isLive;
  final String? liveTitle;
  final int viewerCount;
  final int newProductsCount;
  final double rating;
  final bool isFollowing;

  FollowingStoreItem copyWith({bool? isFollowing}) {
    return FollowingStoreItem(
      id: id,
      name: name,
      category: category,
      avatarUrl: avatarUrl,
      isLive: isLive,
      liveTitle: liveTitle,
      viewerCount: viewerCount,
      newProductsCount: newProductsCount,
      rating: rating,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

class FollowingScreen extends StatefulWidget {
  const FollowingScreen({
    super.key,
    this.currentUid,
    this.sellerCompanyName,
    this.userName = 'Pembeli',
    this.memberTier = 'Member',
    this.walletBalance = 'Rp 0',
    this.coins = 0,
    this.pendingOrdersCount = 0,
    this.initialStores = const [],
    this.onRefresh,
    this.onJoinLive,
    this.onOpenStore,
  });

  final String? currentUid;
  final String? sellerCompanyName;
  final String userName;
  final String memberTier;
  final String walletBalance;
  final int coins;
  final int pendingOrdersCount;
  final List<FollowingStoreItem> initialStores;
  final Future<List<FollowingStoreItem>> Function()? onRefresh;
  final ValueChanged<FollowingStoreItem>? onJoinLive;
  final ValueChanged<FollowingStoreItem>? onOpenStore;

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  late List<FollowingStoreItem> _stores;
  String _query = '';
  bool _liveOnly = false;
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    _stores = List<FollowingStoreItem>.from(widget.initialStores);
  }

  List<String> get _categories {
    final set = <String>{'Semua'};
    for (final s in _stores) {
      set.add(s.category);
    }
    return set.toList();
  }

  List<FollowingStoreItem> get _filteredStores {
    final list = _stores.where((store) {
      if (_liveOnly && !store.isLive) return false;
      if (_selectedCategory != 'Semua' && store.category != _selectedCategory) {
        return false;
      }
      if (_query.trim().isNotEmpty) {
        final q = _query.toLowerCase();
        final matchName = store.name.toLowerCase().contains(q);
        final matchLive = (store.liveTitle ?? '').toLowerCase().contains(q);
        if (!matchName && !matchLive) return false;
      }
      return true;
    }).toList();

    // Prioritas utama: yang sedang streaming (Live) di paling atas
    list.sort((a, b) {
      if (a.isLive == b.isLive) {
        return b.viewerCount.compareTo(a.viewerCount);
      }
      return a.isLive ? -1 : 1;
    });
    return list;
  }

  Future<void> _handleRefresh() async {
    if (widget.onRefresh != null) {
      final updated = await widget.onRefresh!();
      if (!mounted) return;
      setState(() => _stores = List<FollowingStoreItem>.from(updated));
    }
  }

  void _toggleFollow(FollowingStoreItem store) {
    setState(() {
      _stores = _stores
          .map(
            (item) => item.id == store.id
                ? item.copyWith(isFollowing: !item.isFollowing)
                : item,
          )
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final liveCount = _stores.where((s) => s.isLive).length;

    return Scaffold(
      appBar: FollowingAppBar(
        totalCount: _stores.length,
        liveCount: liveCount,
        liveOnly: _liveOnly,
        onQueryChanged: (value) => setState(() => _query = value),
        onToggleLiveOnly: () => setState(() => _liveOnly = !_liveOnly),
        onOpenEndDrawer: () => Scaffold.of(context).openEndDrawer(),
      ),
      drawer: FollowingDrawer(
        currentUid: widget.currentUid,
        sellerCompanyName: widget.sellerCompanyName,
        liveCount: liveCount,
        onFilterLive: () {
          Navigator.of(context).pop();
          setState(() => _liveOnly = true);
        },
        onShowAll: () {
          Navigator.of(context).pop();
          setState(() {
            _liveOnly = false;
            _selectedCategory = 'Semua';
          });
        },
      ),
      endDrawer: FollowingEndDrawer(
        userName: widget.userName,
        memberTier: widget.memberTier,
        walletBalance: widget.walletBalance,
        coins: widget.coins,
        pendingOrdersCount: widget.pendingOrdersCount,
        selectedCategory: _selectedCategory,
        categories: _categories,
        onSelectCategory: (cat) {
          Navigator.of(context).pop();
          setState(() => _selectedCategory = cat);
        },
        onResetFilters: () {
          Navigator.of(context).pop();
          setState(() {
            _liveOnly = false;
            _selectedCategory = 'Semua';
            _query = '';
          });
        },
      ),
      body: FollowingBody(
        stores: _filteredStores,
        liveOnly: _liveOnly,
        selectedCategory: _selectedCategory,
        onRefresh: _handleRefresh,
        onClearFilter: () => setState(() {
          _liveOnly = false;
          _selectedCategory = 'Semua';
          _query = '';
        }),
        onJoinLive: (store) {
          if (widget.onJoinLive != null) {
            widget.onJoinLive!(store);
          } else {
            context.push('/live/${store.id}');
          }
        },
        onOpenStore: (store) {
          if (widget.onOpenStore != null) {
            widget.onOpenStore!(store);
          } else {
            context.push('/stores/${store.id}');
          }
        },
        onToggleFollow: _toggleFollow,
      ),
    );
  }
}
