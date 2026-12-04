import 'package:flutter/material.dart';
import 'package:shared_services/shared_services.dart';

class AuthGate extends StatelessWidget {
  final AuthSessionNotifier sessionNotifier;
  final Widget homeScreen;
  final Widget loginScreen;
  final Widget Function(VoidCallback onLoginSuccess) loginBuilder;

  const AuthGate({
    super.key,
    required this.sessionNotifier,
    required this.homeScreen,
    required this.loginScreen,
    required this.loginBuilder,
  });
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sessionNotifier,
      builder: (context, _) {
        if (!sessionNotifier.isInitialized) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (sessionNotifier.isLoggedIn) {
          return homeScreen;
        }

        return loginBuilder(() async {
          await sessionNotifier.refreshSession();
          if (context.mounted) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          }
        });
      },
    );
  }
}
