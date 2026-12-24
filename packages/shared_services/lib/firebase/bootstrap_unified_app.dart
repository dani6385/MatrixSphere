import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_services/services/unified_services.dart';

// Sesuaikan dengan file unified_services.dart Anda


Future<void> bootstrapUnifiedApp({
  required MatrixAppSource app,
  required Widget Function() appBuilder,
  FirebaseOptions? firebaseOptions,
  bool enableCrashlyticsInDebug = false,
}) async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(options: firebaseOptions);
        }
      } catch (e, st) {
        debugPrint('[BOOTSTRAP] Firebase.initializeApp gagal: $e\n$st');
      }

      if (Firebase.apps.isNotEmpty) {
        await UnifiedService.instance.initializeForApp(
          app,
          enableCrashlyticsInDebug: enableCrashlyticsInDebug,
        );
      }

      runApp(appBuilder());
    },
    (error, stackTrace) {
      debugPrint('[BOOTSTRAP] Uncaught error: $error\n$stackTrace');
      if (Firebase.apps.isNotEmpty) {
        unawaited(
          UnifiedService.instance.recordCrash(
            app: app,
            error: error,
            stackTrace: stackTrace,
            reason: 'runZonedGuarded',
            fatal: true,
          ),
        );
      }
    },
  );
}
