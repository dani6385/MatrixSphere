import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';


class TelemetryObserver extends NavigatorObserver {
  TelemetryObserver({
    this.app = MatrixAppSource.shopSphere,
  });

  final MatrixAppSource app;

  void _recordRoute(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null || name.isEmpty) return;

    UnifiedService.instance.setCurrentRoute(name);
    unawaited(
      UnifiedService.instance.logScreenView(
        appKey: app.key,
        appLabel: app.label,
        screenName: name,
      ),
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _recordRoute(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _recordRoute(newRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _recordRoute(previousRoute);
  }
}
