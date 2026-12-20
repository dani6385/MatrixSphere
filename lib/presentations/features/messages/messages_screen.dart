// lib/peresentation/screens//Chat__screen.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'widgets/messages_appbar.dart';
import 'widgets/messages_body.dart';
import 'widgets/messages_main_drawer.dart';
import 'widgets/messages_end_drawer.dart';

class MessangerScreen extends StatefulWidget {
  final String? peerId;
  final String? peerName;
  final String? currentUserId;
  final String? currentUserName;
  const MessangerScreen({
    super.key,
    this.peerId,
    this.peerName,
    this.currentUserId,
    this.currentUserName,
  });

  @override
  State<MessangerScreen> createState() => _MessangerScreenState();
}

class _MessangerScreenState extends State<MessangerScreen> {
  String buildDirectChatId(String uidA, String uidB) {
    final sorted = [uidA.trim(), uidB.trim()]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  @override
  Widget build(BuildContext context) {
    final authUid = FirebaseAuth.instance.currentUser?.uid ?? 'guest_user';
    final currentUid = (widget.currentUserId?.trim().isNotEmpty == true)
        ? widget.currentUserId!.trim()
        : authUid;
    final peerUid = (widget.peerId?.trim().isNotEmpty == true)
        ? widget.peerId!.trim()
        : 'peer_user';
    final peerDisplayName = (widget.peerName?.trim().isNotEmpty == true)
        ? widget.peerName!.trim()
        : 'Nama Toko / Pembeli';
    return Scaffold(
      appBar: ChatAppBar(),
      drawerEnableOpenDragGesture: false,
      endDrawerEnableOpenDragGesture: false,
      drawer: ChatMainDrawer(),
      endDrawer: ChatEndDrawer(),
      body: MessangerBody(
        chatId: buildDirectChatId(currentUid, peerUid),
        peerId: peerDisplayName,
        peerName: 'Nama Toko / Pembeli',
      ),
    );
  }
}
