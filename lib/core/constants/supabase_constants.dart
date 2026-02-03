import '../../config/environment.dart';

/// Supabase configuration constants
/// 
/// Now using Environment class for configuration.
/// Values can be overridden with --dart-define flags.
class SupabaseConstants {
  SupabaseConstants._();

  /// Supabase project URL
  static String get supabaseUrl => Environment.supabaseUrl;

  /// Supabase anonymous key (public key - safe to expose)
  static String get supabaseAnonKey => Environment.supabaseAnonKey;

  /// Check if Supabase is properly configured
  static bool get isConfigured => Environment.isConfigured;
}
