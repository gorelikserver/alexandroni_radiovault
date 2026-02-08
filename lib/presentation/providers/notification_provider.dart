import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/notification_remote_datasource.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../data/services/notification_service.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';
import 'auth_provider.dart';

/// Notification repository provider
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(
    remoteDataSource: NotificationRemoteDataSource(),
  );
});

/// Notifications list provider for current user
final notificationsProvider =
    FutureProvider.autoDispose<List<AppNotification>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return [];
  }

  final repository = ref.watch(notificationRepositoryProvider);
  final result = await repository.getNotifications(user.id);

  return result.fold(
    (failure) => throw Exception(failure.message),
    (notifications) => notifications,
  );
});

/// Unread notifications provider
final unreadNotificationsProvider =
    Provider.autoDispose<AsyncValue<List<AppNotification>>>((ref) {
  final notificationsAsync = ref.watch(notificationsProvider);

  return notificationsAsync.when(
    data: (notifications) {
      final unread = notifications.where((n) => !n.isRead).toList();
      return AsyncValue.data(unread);
    },
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

/// Unread count provider
final unreadCountProvider = Provider.autoDispose<AsyncValue<int>>((ref) {
  final unreadAsync = ref.watch(unreadNotificationsProvider);

  return unreadAsync.when(
    data: (unread) => AsyncValue.data(unread.length),
    loading: () => const AsyncValue.loading(),
    error: (error, stack) => AsyncValue.error(error, stack),
  );
});

/// Notification controller for mutations
class NotificationController extends StateNotifier<AsyncValue<void>> {
  final NotificationRepository _repository;
  final Ref _ref;

  NotificationController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  Future<void> markAsRead(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.markAsRead(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) {
        _ref.invalidate(notificationsProvider);
        return const AsyncValue.data(null);
      },
    );
  }

  Future<void> markAllAsRead() async {
    final user = _ref.read(currentUserProvider);
    if (user == null) return;

    state = const AsyncValue.loading();
    final result = await _repository.markAllAsRead(user.id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) {
        _ref.invalidate(notificationsProvider);
        return const AsyncValue.data(null);
      },
    );
  }

  Future<void> deleteNotification(String id) async {
    state = const AsyncValue.loading();
    final result = await _repository.deleteNotification(id);
    state = result.fold(
      (failure) => AsyncValue.error(failure.message, StackTrace.current),
      (_) {
        _ref.invalidate(notificationsProvider);
        return const AsyncValue.data(null);
      },
    );
  }
}

/// Notification controller provider
final notificationControllerProvider =
    StateNotifierProvider<NotificationController, AsyncValue<void>>((ref) {
  return NotificationController(
    ref.watch(notificationRepositoryProvider),
    ref,
  );
});

/// Provider for the push notification service
final pushNotificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// Provider for push notification logs
final pushNotificationLogsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final notificationService = ref.watch(pushNotificationServiceProvider);
  return await notificationService.getNotificationLogs();
});
