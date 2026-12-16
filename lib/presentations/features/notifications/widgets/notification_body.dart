// matrixsphere/apps/shop_sphere/lib/peresentation/screens/notification/Notification_body.dart
import 'package:flutter/material.dart';

class NotificationBody extends StatefulWidget {
  const NotificationBody({super.key});

  @override
  State<NotificationBody> createState() => _NotificationBodyState();
}

class _NotificationBodyState extends State<NotificationBody> {
  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Shop Body'));
  }
}
