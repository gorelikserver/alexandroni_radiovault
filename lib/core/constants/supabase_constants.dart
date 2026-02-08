/// Supabase configuration constants
///
/// For development: Values are hardcoded below
/// For production: Use --dart-define or environment variables
class SupabaseConstants {
  SupabaseConstants._();

  /// Supabase project URL
  static const String supabaseUrl = 'https://snfdeaviitvyvkppselr.supabase.co';

  /// Supabase anonymous key (public key - safe to expose)
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNuZmRlYXZpaXR2eXZrcHBzZWxyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAwNDE3NjUsImV4cCI6MjA4NTYxNzc2NX0.19HN535XlQukqQ3gKTj9musdIXrBy7_XIaHlIYJSb4I';

  /// Check if Supabase is properly configured
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
