import 'package:intl/intl.dart';

/// Hebrew formatting utilities for dates, numbers, and text
class HebrewFormatters {
  HebrewFormatters._();

  // Date formatters
  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy', 'he_IL');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm', 'he_IL');
  static final DateFormat _timeFormat = DateFormat('HH:mm', 'he_IL');
  static final DateFormat _monthYearFormat = DateFormat('MMMM yyyy', 'he_IL');

  /// Format date (e.g., "25/12/2023")
  static String formatDate(DateTime date) {
    return _dateFormat.format(date);
  }

  /// Format date and time (e.g., "25/12/2023 14:30")
  static String formatDateTime(DateTime dateTime) {
    return _dateTimeFormat.format(dateTime);
  }

  /// Format time (e.g., "14:30")
  static String formatTime(DateTime time) {
    return _timeFormat.format(time);
  }

  /// Format month and year (e.g., "דצמבר 2023")
  static String formatMonthYear(DateTime date) {
    return _monthYearFormat.format(date);
  }

  /// Format relative time in Hebrew
  static String relativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inSeconds < 60) {
      return 'כרגע';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      if (minutes == 1) return 'לפני דקה';
      if (minutes == 2) return 'לפני שתי דקות';
      return 'לפני $minutes דקות';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      if (hours == 1) return 'לפני שעה';
      if (hours == 2) return 'לפני שעתיים';
      return 'לפני $hours שעות';
    } else if (difference.inDays == 1) {
      return 'אתמול';
    } else if (difference.inDays < 7) {
      return 'לפני ${difference.inDays} ימים';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      if (weeks == 1) return 'לפני שבוע';
      if (weeks == 2) return 'לפני שבועיים';
      return 'לפני $weeks שבועות';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      if (months == 1) return 'לפני חודש';
      if (months == 2) return 'לפני חודשיים';
      return 'לפני $months חודשים';
    } else {
      return formatDate(dateTime);
    }
  }

  /// Format number with thousands separator (e.g., "1,234,567")
  static String formatNumber(num number) {
    final formatter = NumberFormat('#,###', 'he_IL');
    return formatter.format(number);
  }

  /// Format currency in Israeli Shekels (e.g., "₪1,234.56")
  static String formatCurrency(num amount, {int decimalDigits = 2}) {
    final formatter = NumberFormat.currency(
      locale: 'he_IL',
      symbol: '₪',
      decimalDigits: decimalDigits,
    );
    return formatter.format(amount);
  }

  /// Format percentage (e.g., "75%")
  static String formatPercentage(num value, {int decimalDigits = 0}) {
    final formatter = NumberFormat.percentPattern('he_IL');
    formatter.minimumFractionDigits = decimalDigits;
    formatter.maximumFractionDigits = decimalDigits;
    return formatter.format(value / 100);
  }

  /// Format file size in Hebrew (e.g., "1.5 MB")
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes בייט';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Format phone number (e.g., "050-1234567" → "050-123-4567")
  static String formatPhoneNumber(String phone) {
    // Remove all non-digit characters
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    if (digits.length == 10) {
      // Israeli mobile/landline: 0XX-XXX-XXXX
      return '${digits.substring(0, 3)}-${digits.substring(3, 6)}-${digits.substring(6)}';
    } else if (digits.length == 9) {
      // Old format: 0X-XXX-XXXX
      return '${digits.substring(0, 2)}-${digits.substring(2, 5)}-${digits.substring(5)}';
    }
    return phone; // Return original if format unknown
  }

  /// Truncate text with ellipsis
  static String truncate(String text, int maxLength, {String ellipsis = '...'}) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength - ellipsis.length)}$ellipsis';
  }

  /// Pluralize Hebrew words based on count
  static String pluralize(int count, String singular, String dual, String plural) {
    if (count == 1) return singular;
    if (count == 2) return dual;
    return plural;
  }

  /// Format device count in Hebrew
  static String formatDeviceCount(int count) {
    return pluralize(count, 'מכשיר אחד', 'שני מכשירים', '$count מכשירים');
  }

  /// Format user count in Hebrew
  static String formatUserCount(int count) {
    return pluralize(count, 'משתמש אחד', 'שני משתמשים', '$count משתמשים');
  }

  /// Format transaction count in Hebrew
  static String formatTransactionCount(int count) {
    return pluralize(count, 'תנועה אחת', 'שתי תנועות', '$count תנועות');
  }

  /// Parse date from string
  static DateTime? parseDate(String dateString) {
    try {
      return _dateFormat.parse(dateString);
    } catch (e) {
      return null;
    }
  }

  /// Parse date-time from string
  static DateTime? parseDateTime(String dateTimeString) {
    try {
      return _dateTimeFormat.parse(dateTimeString);
    } catch (e) {
      return null;
    }
  }
}
