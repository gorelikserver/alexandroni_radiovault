import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/fcm_service.dart'
    if (dart.library.html) '../../data/services/fcm_service_web.dart';

/// FCM Service provider
final fcmServiceProvider = Provider<FCMService>((ref) {
  return FCMService();
});

/// FCM initialization provider
final fcmInitializationProvider = FutureProvider<bool>((ref) async {
  try {
    final fcmService = ref.watch(fcmServiceProvider);
    await fcmService.initialize();
    return true;
  } catch (e) {
    print('❌ FCM initialization failed: $e');
    return false;
  }
});

/// FCM token provider
final fcmTokenProvider = Provider<String?>((ref) {
  final fcmService = ref.watch(fcmServiceProvider);
  return fcmService.fcmToken;
});

/// FCM enabled status provider
final fcmEnabledProvider = Provider<bool>((ref) {
  final fcmService = ref.watch(fcmServiceProvider);
  return fcmService.isInitialized;
});
