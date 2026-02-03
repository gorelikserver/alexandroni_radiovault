import '../localization/app_strings.dart';

/// Hebrew validation utilities for forms
class HebrewValidators {
  HebrewValidators._();

  /// Validates that a field is not empty
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    return null;
  }

  /// Validates email format
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    final emailRegex = RegExp(
      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
      caseSensitive: false,
    );
    if (!emailRegex.hasMatch(value.trim())) {
      return AppStrings.invalidEmail;
    }
    return null;
  }

  /// Validates Israeli phone number
  /// Formats: 05X-XXXXXXX, 0X-XXXXXXX, or without dashes
  static String? phone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    // Remove dashes and spaces
    final cleanPhone = value.replaceAll(RegExp(r'[-\s]'), '');
    // Israeli phone regex: starts with 0, followed by 2-9, then 7-8 more digits
    final phoneRegex = RegExp(r'^0[2-9]\d{7,8}$');
    if (!phoneRegex.hasMatch(cleanPhone)) {
      return AppStrings.invalidPhone;
    }
    return null;
  }

  /// Validates password length
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return AppStrings.fieldRequired;
    }
    if (value.length < 6) {
      return AppStrings.passwordTooShort;
    }
    return null;
  }

  /// Validates that passwords match
  static String? Function(String?) confirmPassword(String originalPassword) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return AppStrings.fieldRequired;
      }
      if (value != originalPassword) {
        return AppStrings.passwordsDoNotMatch;
      }
      return null;
    };
  }

  /// Validates minimum length
  static String? Function(String?) minLength(int length, [String? message]) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return AppStrings.fieldRequired;
      }
      if (value.length < length) {
        return message ?? 'מינימום $length תווים';
      }
      return null;
    };
  }

  /// Validates maximum length
  static String? Function(String?) maxLength(int length, [String? message]) {
    return (String? value) {
      if (value != null && value.length > length) {
        return message ?? 'מקסימום $length תווים';
      }
      return null;
    };
  }

  /// Validates that the value is a positive number
  static String? positiveNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    final number = int.tryParse(value.trim());
    if (number == null) {
      return AppStrings.invalidNumber;
    }
    if (number <= 0) {
      return AppStrings.mustBePositive;
    }
    return null;
  }

  /// Validates that the value is a non-negative number (including zero)
  static String? nonNegativeNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    final number = int.tryParse(value.trim());
    if (number == null) {
      return AppStrings.invalidNumber;
    }
    if (number < 0) {
      return 'חייב להיות מספר חיובי או אפס';
    }
    return null;
  }

  /// Validates that the value is a valid decimal number
  static String? decimal(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.fieldRequired;
    }
    final number = double.tryParse(value.trim());
    if (number == null) {
      return AppStrings.invalidNumber;
    }
    return null;
  }

  /// Validates that the value is within a range
  static String? Function(String?) range(int min, int max, [String? message]) {
    return (String? value) {
      if (value == null || value.trim().isEmpty) {
        return AppStrings.fieldRequired;
      }
      final number = int.tryParse(value.trim());
      if (number == null) {
        return AppStrings.invalidNumber;
      }
      if (number < min || number > max) {
        return message ?? 'הערך חייב להיות בין $min ל-$max';
      }
      return null;
    };
  }

  /// Composes multiple validators
  static String? Function(String?) compose(
    List<String? Function(String?)> validators,
  ) {
    return (String? value) {
      for (final validator in validators) {
        final error = validator(value);
        if (error != null) {
          return error;
        }
      }
      return null;
    };
  }
}
