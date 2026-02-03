// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:radio_inventory/core/localization/app_strings.dart';
import 'package:radio_inventory/core/theme/app_theme.dart';
import 'package:radio_inventory/presentation/screens/home_screen.dart';

void main() {
  testWidgets('HomeScreen displays app name and welcome message', (WidgetTester tester) async {
    // Build HomeScreen in a MaterialApp with our custom theme
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const HomeScreen(),
      ),
    );

    // Verify that the app name is displayed
    expect(find.text(AppStrings.appName), findsOneWidget);
    
    // Verify that the welcome message is displayed
    expect(find.text(AppStrings.welcome), findsOneWidget);

    // Verify that the radio icon is present
    expect(find.byIcon(Icons.radio), findsOneWidget);
  });
}
