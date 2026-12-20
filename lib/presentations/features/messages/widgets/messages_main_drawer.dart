// lib/peresentation/screens/chats/widgets/chat_main_drawer.dart
import 'package:flutter/material.dart';

class ChatMainDrawer extends StatelessWidget {
  const ChatMainDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: const [
          DrawerHeader(
            child: Text('Main Menu'),
          ),
        ],
      ),
    );
  }
}