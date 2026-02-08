/// Application-wide constants
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'ניהול מלאי רדיו';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  // Storage Buckets
  static const String devicePhotosBucket = 'device-photos';
  static const String signaturesBucket = 'signatures';
  static const String documentsBucket = 'documents';

  // Pagination
  static const int defaultPageSize = 20;
  static const int maxPageSize = 100;

  // Image Settings
  static const int maxImageWidth = 1920;
  static const int maxImageHeight = 1920;
  static const int imageQuality = 85;
  static const int thumbnailWidth = 200;
  static const int thumbnailQuality = 80;
  static const int maxFileSizeMB = 10;

  // Cache Settings
  static const Duration cacheExpiration = Duration(hours: 24);
  static const int maxCacheSize = 100;

  // Validation
  static const int minPasswordLength = 6;
  static const int maxNameLength = 255;
  static const int maxDescriptionLength = 1000;

  // Date Formats
  static const String dateFormat = 'dd/MM/yyyy';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';
  static const String timeFormat = 'HH:mm';

  // QR Code Settings
  static const int qrCodeSize = 300;
  static const int qrCodePadding = 20;

  // Notification Settings
  static const Duration notificationDuration = Duration(seconds: 3);
  static const int maxNotifications = 50;

  // Debounce Duration
  static const Duration searchDebounce = Duration(milliseconds: 500);

  // Timeouts
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration uploadTimeout = Duration(minutes: 5);
}
