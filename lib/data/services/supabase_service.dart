import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/supabase_constants.dart';

/// Supabase service for centralized database access
class SupabaseService {
  SupabaseService._();

  static SupabaseClient? _client;

  /// Get the Supabase client instance
  static SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase has not been initialized. Call initialize() first.');
    }
    return _client!;
  }

  /// Initialize Supabase
  static Future<void> initialize() async {
    if (!SupabaseConstants.isConfigured) {
      throw Exception(
        'Supabase is not configured. Please set SUPABASE_URL and SUPABASE_ANON_KEY environment variables.',
      );
    }

    await Supabase.initialize(
      url: SupabaseConstants.supabaseUrl,
      anonKey: SupabaseConstants.supabaseAnonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
      realtimeClientOptions: const RealtimeClientOptions(
        logLevel: RealtimeLogLevel.info,
      ),
      storageOptions: const StorageClientOptions(
        retryAttempts: 3,
      ),
    );

    _client = Supabase.instance.client;
  }

  /// Test database connection
  static Future<bool> testConnection() async {
    try {
      final response = await client
          .from('users')
          .select('id')
          .limit(1);
      return true;
    } catch (e) {
      print('Supabase connection test failed: $e');
      return false;
    }
  }

  /// Get auth state changes stream
  static Stream<AuthState> get authStateChanges {
    return client.auth.onAuthStateChange;
  }

  /// Get current user
  static User? get currentUser => client.auth.currentUser;

  /// Get current user ID
  static String? get currentUserId => client.auth.currentUser?.id;

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Sign in with email and password
  static Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  /// Sign out
  static Future<void> signOut() async {
    await client.auth.signOut();
  }

  /// Reset password
  static Future<void> resetPassword({required String email}) async {
    await client.auth.resetPasswordForEmail(email);
  }

  /// Update password
  static Future<UserResponse> updatePassword({
    required String newPassword,
  }) async {
    return await client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  /// Get storage bucket
  static SupabaseStorageClient get storage => client.storage;

  /// Get specific storage bucket
  static StorageFileApi getStorageBucket(String bucketName) {
    return client.storage.from(bucketName);
  }

  /// Get realtime channel
  static RealtimeChannel channel(String channelName) {
    return client.channel(channelName);
  }
}
