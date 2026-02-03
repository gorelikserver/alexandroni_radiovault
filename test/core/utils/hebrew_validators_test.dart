import 'package:flutter_test/flutter_test.dart';
import 'package:radio_inventory/core/localization/app_strings.dart';
import 'package:radio_inventory/core/utils/hebrew_validators.dart';

void main() {
  group('HebrewValidators', () {
    group('required', () {
      test('should return fieldRequired error when value is null', () {
        expect(HebrewValidators.required(null), AppStrings.fieldRequired);
      });

      test('should return fieldRequired error when value is empty', () {
        expect(HebrewValidators.required(''), AppStrings.fieldRequired);
      });

      test('should return fieldRequired error when value is only whitespace', () {
        expect(HebrewValidators.required('   '), AppStrings.fieldRequired);
      });

      test('should return null when value is not empty', () {
        expect(HebrewValidators.required('valid'), null);
      });
    });

    group('email', () {
      test('should return fieldRequired error when value is empty', () {
        expect(HebrewValidators.email(''), AppStrings.fieldRequired);
      });

      test('should return invalidEmail error when email format is incorrect', () {
        expect(HebrewValidators.email('invalid-email'), AppStrings.invalidEmail);
        expect(HebrewValidators.email('test@'), AppStrings.invalidEmail);
        expect(HebrewValidators.email('test@domain'), AppStrings.invalidEmail);
      });

      test('should return null when email format is correct', () {
        expect(HebrewValidators.email('test@example.com'), null);
        expect(HebrewValidators.email('user.name@domain.co.il'), null);
      });
    });

    group('phone', () {
      test('should return fieldRequired error when value is empty', () {
        expect(HebrewValidators.phone(''), AppStrings.fieldRequired);
      });

      test('should return invalidPhone error when phone format is incorrect', () {
        expect(HebrewValidators.phone('12345'), AppStrings.invalidPhone);
        expect(HebrewValidators.phone('012345678'), AppStrings.invalidPhone); // Starts with 01 (invalid)
      });

      test('should return null when phone format is correct', () {
        expect(HebrewValidators.phone('0501234567'), null);
        expect(HebrewValidators.phone('050-1234567'), null);
        expect(HebrewValidators.phone('03-1234567'), null);
        expect(HebrewValidators.phone('031234567'), null);
      });
    });

    group('password', () {
      test('should return fieldRequired error when value is empty', () {
        expect(HebrewValidators.password(''), AppStrings.fieldRequired);
      });

      test('should return passwordTooShort when length < 6', () {
        expect(HebrewValidators.password('12345'), AppStrings.passwordTooShort);
      });

      test('should return null when length >= 6', () {
        expect(HebrewValidators.password('123456'), null);
      });
    });

    group('positiveNumber', () {
      test('should return fieldRequired when empty', () {
        expect(HebrewValidators.positiveNumber(''), AppStrings.fieldRequired);
      });

      test('should return invalidNumber when not a number', () {
        expect(HebrewValidators.positiveNumber('abc'), AppStrings.invalidNumber);
      });

      test('should return mustBePositive when number <= 0', () {
        expect(HebrewValidators.positiveNumber('0'), AppStrings.mustBePositive);
        expect(HebrewValidators.positiveNumber('-1'), AppStrings.mustBePositive);
      });

      test('should return null when number > 0', () {
        expect(HebrewValidators.positiveNumber('1'), null);
        expect(HebrewValidators.positiveNumber('100'), null);
      });
    });
  });
}
