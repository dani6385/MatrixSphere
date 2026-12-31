import 'dart:async';

import 'package:flutter/material.dart';
import 'package:matrix_sphere/navigations/app_navigation.dart';
import 'package:shared_services/shared_services.dart';

import 'data/live_data.dart';
import 'shop_live_detail_screen.dart';
import 'widgets/live_appbar.dart';
import 'widgets/live_body.dart';
import 'widgets/live_end_drawer.dart';
import 'widgets/live_main_drawer.dart';

/// Halaman penangkap siaran langsung (live streaming) dari seller untuk pembeli.
class ShopLiveScreen extends StatefulWidget {
  const ShopLiveScreen({super.key, this.streamsPath = 'live_streams'});

  final String streamsPath;

  @override
  State<ShopLiveScreen> createState() => _ShopLiveScreenState();
}

class _ShopLiveScreenState extends State<ShopLiveScreen> {
  final TextEditingController _searchController = TextEditingController();
  late Stream<List<SellerLiveStreamItem>> _streamsStream;
  LiveFilter _filter = LiveFilter.all;
  String? _selectedCategory;
  String _query = '';
  int _liveCount = 0;
  int _scheduledCount = 0;
  String? _streamError;
  List<String> _categories = const <String>[];

  @override
  void initState() {
    super.initState();
    _streamsStream = _buildStream();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Stream<List<SellerLiveStreamItem>> _buildStream() {
    return rtdbService
        .watchList<SellerLiveStreamItem>(
          widget.streamsPath,
          fromMap: SellerLiveStreamItem.fromMap,
        )
        .map((items) {
          final live = items.where((e) => e.isLive).length;
          final scheduled = items.length - live;
          final cats =
              items
                  .map((e) => e.category.trim())
                  .where((e) => e.isNotEmpty)
                  .toSet()
                  .toList()
                ..sort();
          if (mounted) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              if (_streamError != null ||
                  _liveCount != live ||
                  _scheduledCount != scheduled ||
                  _categories.join('|') != cats.join('|')) {
                setState(() {
                  _streamError = null;
                  _liveCount = live;
                  _scheduledCount = scheduled;
                  _categories = cats;
                });
              }
            });
          }
          return items;
        })
        .handleError((Object error) {
          if (!mounted) return;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(() {
              _streamError =
                  'Tidak dapat membaca "${widget.streamsPath}": $error';
            });
          });
        });
  }

  void _refresh() {
    setState(() {
      _streamError = null;
      _streamsStream = _buildStream();
    });
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _filter = LiveFilter.all;
      _selectedCategory = null;
    });
  }

  List<SellerLiveStreamItem> _applyFilters(List<SellerLiveStreamItem> source) {
    final q = _query.trim().toLowerCase();
    final filtered = source.where((item) {
      if (_filter == LiveFilter.liveOnly && !item.isLive) return false;
      if (_filter == LiveFilter.scheduled && item.isLive) return false;
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.title.toLowerCase().contains(q) ||
          item.shopName.toLowerCase().contains(q) ||
          item.category.toLowerCase().contains(q);
    }).toList();

    filtered.sort((a, b) {
      if (a.isLive != b.isLive) return a.isLive ? -1 : 1;
      return b.viewerCount.compareTo(a.viewerCount);
    });
    return filtered;
  }

  void _openStreamSheet(SellerLiveStreamItem item) {
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (ctx) => ShopLiveDetailScreen(
            item: item,
            onOpenCart: () {
              Navigator.of(ctx).pop();
              AppNavigation.pushToCart(context);
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: LiveAppBar(liveCount: _liveCount, onRefresh: _refresh),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: LiveMainDrawer(
        liveCount: _liveCount,
        totalStreams: _liveCount + _scheduledCount,
        onRefresh: _refresh,
      ),
      endDrawer: LiveEndDrawer(
        activeFilter: _filter,
        categories: _categories,
        selectedCategory: _selectedCategory,
        onFilterChanged: (value) => setState(() => _filter = value),
        onCategorySelected: (value) =>
            setState(() => _selectedCategory = value),
        onReset: _resetFilters,
        liveCount: _liveCount,
        scheduledCount: _scheduledCount,
      ),
      body: LiveBody(
        streamsStream: _streamsStream,
        errorMessage: _streamError,
        searchController: _searchController,
        query: _query,
        filter: _filter,
        onQueryChanged: (value) => setState(() => _query = value),
        onClearQuery: () {
          _searchController.clear();
          setState(() => _query = '');
        },
        onFilterChanged: (value) => setState(() => _filter = value),
        onRefresh: _refresh,
        onOpenFollow: () => AppNavigation.pushToFollowStore(context),
        onTapStream: _openStreamSheet,
        applyFilters: _applyFilters,
      ),
    );
  }
}
