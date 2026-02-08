import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/enums/notification_type.dart';

/// Service for sending push notifications via Supabase Edge Function
class NotificationService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Send notification to a specific user
  Future<bool> sendToUser({
    required String userId,
    required String title,
    required String body,
    required NotificationType notificationType,
    Map<String, String>? data,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'send-notification',
        body: {
          'userId': userId,
          'title': title,
          'body': body,
          'notificationType': notificationType.name,
          if (data != null) 'data': data,
        },
      );

      if (response.status == 200) {
        final result = response.data as Map<String, dynamic>;
        return result['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error sending notification to user: $e');
      return false;
    }
  }

  /// Send notification to multiple users
  Future<bool> sendToUsers({
    required List<String> userIds,
    required String title,
    required String body,
    required NotificationType notificationType,
    Map<String, String>? data,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'send-notification',
        body: {
          'userIds': userIds,
          'title': title,
          'body': body,
          'notificationType': notificationType.name,
          if (data != null) 'data': data,
        },
      );

      if (response.status == 200) {
        final result = response.data as Map<String, dynamic>;
        return result['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error sending notification to users: $e');
      return false;
    }
  }

  /// Send notification to a topic (for group notifications)
  Future<bool> sendToTopic({
    required String topic,
    required String title,
    required String body,
    required NotificationType notificationType,
    Map<String, String>? data,
  }) async {
    try {
      final response = await _supabase.functions.invoke(
        'send-notification',
        body: {
          'topic': topic,
          'title': title,
          'body': body,
          'notificationType': notificationType.name,
          if (data != null) 'data': data,
        },
      );

      if (response.status == 200) {
        final result = response.data as Map<String, dynamic>;
        return result['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error sending notification to topic: $e');
      return false;
    }
  }

  /// Send notification for transaction signature request
  Future<bool> notifySignatureRequired({
    required String recipientId,
    required String transactionId,
    required String deviceName,
  }) async {
    return sendToUser(
      userId: recipientId,
      title: 'נדרשת חתימה',
      body: 'עסקת ציוד דורשת את חתימתך',
      notificationType: NotificationType.signatureRequired,
      data: {
        'transaction_id': transactionId,
        'device_name': deviceName,
      },
    );
  }

  /// Send notification for new transaction request
  Future<bool> notifyTransactionRequest({
    required String transactionId,
    required String transactionType,
  }) async {
    // Send to all admins and logistics users
    final response = await _supabase
        .from('users')
        .select('id')
        .inFilter('role', ['admin', 'logistics']);

    if (response == null || response.isEmpty) {
      return false;
    }

    final userIds = (response as List).map((u) => u['id'] as String).toList();

    return sendToUsers(
      userIds: userIds,
      title: 'בקשת עסקה חדשה',
      body: 'התקבלה בקשה לעסקת ציוד חדשה',
      notificationType: NotificationType.transactionRequest,
      data: {
        'transaction_id': transactionId,
        'transaction_type': transactionType,
      },
    );
  }

  /// Send notification for campaign assignment
  Future<bool> notifyCampaignAssignment({
    required String userId,
    required String campaignId,
    required String campaignName,
  }) async {
    return sendToUser(
      userId: userId,
      title: 'שובצת למבצע',
      body: 'שובצת למבצע חדש: $campaignName',
      notificationType: NotificationType.campaignAssigned,
      data: {
        'campaign_id': campaignId,
        'campaign_name': campaignName,
      },
    );
  }

  /// Send notification for low stock alert
  Future<bool> notifyLowStock({
    required String deviceId,
    required String deviceName,
    required int quantity,
  }) async {
    return sendToTopic(
      topic: 'logistics',
      title: 'התראת מלאי נמוך',
      body: 'מלאי נמוך למוצר: $deviceName (נותרו $quantity)',
      notificationType: NotificationType.lowStock,
      data: {
        'device_id': deviceId,
        'device_name': deviceName,
        'quantity': quantity.toString(),
      },
    );
  }

  /// Get notification logs for the current user
  Future<List<Map<String, dynamic>>> getNotificationLogs({
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('notification_logs')
          .select()
          .order('sent_at', ascending: false)
          .limit(limit);

      return (response as List).cast<Map<String, dynamic>>();
    } catch (e) {
      print('Error fetching notification logs: $e');
      return [];
    }
  }
}
