import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'data/services/supabase_service.dart';
import 'data/services/fcm_service.dart'
    if (dart.library.html) 'data/services/fcm_service_web.dart';
import 'presentation/providers/device_provider.dart';
import 'presentation/providers/theme_provider.dart';
import 'presentation/routes/auth_gate.dart';
import 'presentation/widgets/fcm_navigation_listener.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SharedPreferences
  try {
    await initializeSharedPreferences();
    print('SharedPreferences initialized successfully');
  } catch (e) {
    print('Failed to initialize SharedPreferences: $e');
  }

  // Initialize Supabase
  try {
    await SupabaseService.initialize();
    print('Supabase initialized successfully');
  } catch (e) {
    print('Failed to initialize Supabase: $e');
    // Continue anyway to allow UI development without backend
  }

  // Initialize Firebase Cloud Messaging
  try {
    await FCMService().initialize();
    print('FCM initialized successfully');
  } catch (e) {
    print('Failed to initialize FCM: $e');
    print('Note: FCM requires google-services.json file. Continuing without push notifications.');
    // Continue without FCM - app will work without push notifications
  }

  runApp(
    const ProviderScope(
      child: RadioInventoryApp(),
    ),
  );
}

class RadioInventoryApp extends ConsumerWidget {
  const RadioInventoryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch theme mode from provider
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      // App title
      title: AppConstants.appName,

      // Theme with dynamic theme mode
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,

      // Hebrew locale
      locale: const Locale('he', 'IL'),
      supportedLocales: const [
        Locale('he', 'IL'),
      ],

      // Localization delegates
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // Force RTL direction for all screens
      builder: (context, child) {
        return FCMNavigationListener(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        );
      },

      // Remove debug banner
      debugShowCheckedModeBanner: false,

      // Initial route - AuthGate handles routing based on auth state
      home: const AuthGate(),
    );
  }
}
