import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/services/auth_service.dart';
import '../../domain/entities/app_user.dart';

/// Auth service provider
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// Auth state notifier
class AuthNotifier extends StateNotifier<AsyncValue<AppUser?>> {
  final AuthService _authService;

  AuthNotifier(this._authService) : super(const AsyncValue.loading()) {
    _init();
  }

  /// Initialize auth state
  Future<void> _init() async {
    try {
      // Check if user is already authenticated
      if (_authService.isAuthenticated) {
        final user = await _authService.getUserProfile(
          _authService.currentUserId!,
        );
        state = AsyncValue.data(user);
      } else {
        state = const AsyncValue.data(null);
      }

      // Listen to auth state changes
      _authService.authStateChanges.listen((authState) {
        _handleAuthStateChange(authState);
      });
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// Handle auth state changes
  Future<void> _handleAuthStateChange(AuthState authState) async {
    final event = authState.event;

    if (event == AuthChangeEvent.signedIn) {
      // User signed in
      try {
        final user = await _authService.getUserProfile(
          authState.session!.user.id,
        );
        state = AsyncValue.data(user);
      } catch (e, stackTrace) {
        state = AsyncValue.error(e, stackTrace);
      }
    } else if (event == AuthChangeEvent.signedOut) {
      // User signed out
      state = const AsyncValue.data(null);
    } else if (event == AuthChangeEvent.tokenRefreshed) {
      // Token refreshed, maintain current state
      // No action needed
    }
  }

  /// Sign in
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    state = const AsyncValue.loading();
    try {
      final user = await _authService.signIn(
        email: email,
        password: password,
      );
      state = AsyncValue.data(user);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _authService.signOut();
      state = const AsyncValue.data(null);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  /// Reset password
  Future<void> resetPassword(String email) async {
    await _authService.resetPassword(email: email);
  }

  /// Update password
  Future<void> updatePassword(String newPassword) async {
    await _authService.updatePassword(newPassword: newPassword);
  }

  /// Refresh user profile
  Future<void> refreshProfile() async {
    if (_authService.currentUserId != null) {
      state = const AsyncValue.loading();
      try {
        final user = await _authService.getUserProfile(
          _authService.currentUserId!,
        );
        state = AsyncValue.data(user);
      } catch (e, stackTrace) {
        state = AsyncValue.error(e, stackTrace);
      }
    }
  }
}

/// Auth state provider
final authProvider = StateNotifierProvider<AuthNotifier, AsyncValue<AppUser?>>(
  (ref) {
    return AuthNotifier(ref.read(authServiceProvider));
  },
);

/// Current user provider (helper)
final currentUserProvider = Provider<AppUser?>((ref) {
  final authState = ref.watch(authProvider);
  return authState.value;
});

/// Is authenticated provider (helper)
final isAuthenticatedProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user != null;
});

/// User role provider (helper)
final userRoleProvider = Provider<String?>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role.name;
});

/// Can manage devices provider (helper) - for inventory management
final canManageDevicesProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role.canManageInventory ?? false;
});

/// Can manage users provider (helper)
final canManageUsersProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role.canManageUsers ?? false;
});

/// Can create transactions provider (helper)
final canCreateTransactionsProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role.canCreateTransactions ?? false;
});

/// Can view all departments provider (helper)
final canViewAllDepartmentsProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user?.role.canViewAllDepartments ?? false;
});
