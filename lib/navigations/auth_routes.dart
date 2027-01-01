// D:/matrixsphere/lib/navigations/auth_routes.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:matrix_sphere/navigations/app_routes.dart';
import 'package:shared_services/shared_services.dart';

import 'app_extractor.dart';

List<RouteBase> authRoutes({
  required GlobalKey<NavigatorState> rootNavigatorKey,
  MatrixAppSource appSource = MatrixAppSource.matrixSphere,
  String? loginTitle,
  String? portalLabel,
  String successRoute = AppRoutes.home,
  List<String>? loginNotes,
  Future<LoginAccessResult> Function(User user)? onValidateAccess,
  String? loginOptionHelpText,
  String? activeSessionHint,
  String? forgotPasswordRoute,
  String? userRegisterRoute,
  String? shopRegisterRoute,
  String? guestRoute,
  ValueChanged<bool>? onGuestProgressChanged,
  Future<void> Function(BuildContext context, User user)? onGuestReady,
  bool? lockPortalSelection,
  String? Function()? consumeRejectMessage,
  Listenable? rejectMessageListenable,
}) {
  return <RouteBase>[
    GoRoute(
      path: AppRoutes.loginOption,
      name: 'loginOption',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => LoginOptionScreen(
        appSource: appSource,
        portalLabel: portalLabel,
        successRoute: successRoute,
        helpText: loginOptionHelpText,
        activeSessionHint: activeSessionHint,
        forgotPasswordRoute: forgotPasswordRoute,
        userRegisterRoute: userRegisterRoute,
        guestRoute: guestRoute,
        onValidateAccess: onValidateAccess,
      ),
    ),
    GoRoute(
      path: AppRoutes.guestUser,
      name: 'guestUser',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => GuestUserScreen(
        appSource: appSource,
        portalLabel: portalLabel,
        registerRoute: userRegisterRoute,
        onProgressChanged: onGuestProgressChanged,
        onGuestReady: onGuestReady != null
            ? (user) => onGuestReady(context, user)
            : null,
      ),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => LoginScreen(
        appSource: appSource,
        title: loginTitle,
        portalLabel: portalLabel,
        successRoute: successRoute,
        loginNotes: loginNotes,
        initialMethod: state.uri.queryParameters['method'] ?? 'email',
        onValidateAccess: onValidateAccess,
        forgotPasswordRoute: forgotPasswordRoute,
        userRegisterRoute: userRegisterRoute,
        shopRegisterRoute: shopRegisterRoute,
        consumeRejectMessage: consumeRejectMessage,
        rejectMessageListenable: rejectMessageListenable,
      ),
    ),
  ];
}
