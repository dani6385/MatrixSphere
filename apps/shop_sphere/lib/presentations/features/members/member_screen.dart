import 'package:flutter/material.dart';

import 'widgets/member_app_bar.dart';
import 'widgets/member_body.dart';
import 'widgets/member_end_drawer.dart';
import 'widgets/member_main_drawer.dart';

class MemberScreen extends StatelessWidget {
  const MemberScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      appBar: MemberAppBar(activeCount: 42, totalCount: 55),
      drawer: MemberMainDrawer(
        bannerUrl: 'https://example.com/member-main-banner.jpg',
        photoUrl: 'https://example.com/member-main-photo.jpg',
      ),
      endDrawer: MemberEndDrawer(
        bannerUrl: 'https://example.com/member-end-banner.jpg',
        photoUrl: 'https://example.com/member-end-photo.jpg',
      ),
      body: MemberBody(members: []),
    );
  }
}
