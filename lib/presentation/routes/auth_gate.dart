import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/splash_screen.dart';
import 'app_router.dart';

/// Auth gate that routes users based on authentication state
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          // User not authenticated, show login screen
          return const LoginScreen();
        } else {
          // User authenticated, show main app
          return const AppRouter();
        }
      },
      loading: () => const SplashScreen(),
      error: (error, stackTrace) {
        // Error loading auth state, show login screen
        return const LoginScreen();
      },
    );
  }
}
