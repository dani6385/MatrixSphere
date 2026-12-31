import 'package:flutter/material.dart';
import 'widgets/searching_appbar.dart';
import 'widgets/searching_body.dart';
import 'widgets/searching_main_drawer.dart';
import 'widgets/searching_end_drawer.dart';

class SearchingScreen extends StatefulWidget {
  final String initialQuery;

  const SearchingScreen({super.key, this.initialQuery = ''});

  @override
  State<SearchingScreen> createState() => _SearchingScreenState();
}

class _SearchingScreenState extends State<SearchingScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SearchingAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: const SearchingMainDrawer(),
      endDrawer: const SearchingEndDrawer(),
      body: SearchingBody(initialQuery: widget.initialQuery),
    );
  }
}