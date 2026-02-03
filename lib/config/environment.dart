/// Environment configuration using --dart-define
/// 
/// Usage:
/// Development:
///   flutter run --dart-define=ENVIRONMENT=development
/// 
/// Production:
///   flutter build apk --dart-define=ENVIRONMENT=production \
///     --dart-define=SUPABASE_URL=your_url \
///     --dart-define=SUPABASE_ANON_KEY=your_key
class Environment {
  Environment._();

  /// Current environment (development, staging, production)
  static const String current = String.fromEnvironment(
    'ENVIRONMENT',
    defaultValue: 'development',
  );

  /// Supabase project URL
  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://snfdeaviitvyvkppselr.supabase.co',
  );

  /// Supabase anonymous key
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNuZmRlYXZpaXR2eXZrcHBzZWxyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzAwNDE3NjUsImV4cCI6MjA4NTYxNzc2NX0.19HN535XlQukqQ3gKTj9musdIXrBy7_XIaHlIYJSb4I',
  );

  /// Check if running in development mode
  static bool get isDevelopment => current == 'development';

  /// Check if running in staging mode
  static bool get isStaging => current == 'staging';

  /// Check if running in production mode
  static bool get isProduction => current == 'production';

  /// Check if Supabase is properly configured
  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Get app name with environment suffix
  static String get appName {
    if (isDevelopment) return 'Radio Vault (Dev)';
    if (isStaging) return 'Radio Vault (Staging)';
    return 'Radio Vault';
  }

  /// Enable debug logging in non-production environments
  static bool get enableDebugLogging => !isProduction;
}
