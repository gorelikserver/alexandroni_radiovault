/// Stub FCM service for web platform
/// Firebase Cloud Messaging is not supported on web in this app
class NotificationNavigationData {
  final String type;
  final Map<String, dynamic> data;

  NotificationNavigationData({
    required this.type,
    required this.data,
  });
}

class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  String? get fcmToken => null;
  bool get isInitialized => false;

  Stream<NotificationNavigationData> get navigationStream =>
      const Stream.empty();

  Future<void> initialize() async {
    print('FCM not supported on web platform');
  }

  Future<void> subscribeToTopic(String topic) async {}

  Future<void> unsubscribeFromTopic(String topic) async {}

  Future<void> deleteToken() async {}

  void dispose() {}
}
