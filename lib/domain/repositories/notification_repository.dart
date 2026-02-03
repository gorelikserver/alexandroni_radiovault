import 'package:dartz/dartz.dart';
import '../../core/errors/failures.dart';
import '../entities/notification.dart';

/// Notification repository interface
abstract class NotificationRepository {
  Future<Either<Failure, List<AppNotification>>> getNotifications(
      String userId);
  Future<Either<Failure, AppNotification>> getNotificationById(String id);
  Future<Either<Failure, void>> markAsRead(String id);
  Future<Either<Failure, void>> markAllAsRead(String userId);
  Future<Either<Failure, void>> deleteNotification(String id);
  Future<Either<Failure, int>> getUnreadCount(String userId);
}
