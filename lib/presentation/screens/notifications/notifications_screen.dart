import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/enums/notification_type.dart';
import '../../../domain/entities/notification.dart';
import '../../providers/notification_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_display.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _showUnreadOnly = false;

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider);

    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppTheme.primaryColor.withOpacity(0.1),
                  AppTheme.accentColor.withOpacity(0.05),
                ],
              ),
            ),
          ),
          // Content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                pinned: true,
                expandedHeight: 120,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: const Text(
                    AppStrings.notifications,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  centerTitle: true,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppTheme.primaryColor,
                          AppTheme.accentColor,
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.done_all),
                    onPressed: _markAllAsRead,
                    tooltip: AppStrings.markAllAsRead,
                  ),
                ],
              ),
              // Filter Toggle
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilterChip(
                        label: const Text('רק לא נקראו'),
                        selected: _showUnreadOnly,
                        onSelected: (selected) {
                          setState(() {
                            _showUnreadOnly = selected;
                          });
                        },
                        selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                      ),
                    ],
                  ),
                ),
              ),
              // Notifications List
              notificationsAsync.when(
                data: (notifications) {
                  final filteredNotifications = _showUnreadOnly
                      ? notifications.where((n) => !n.isRead).toList()
                      : notifications;

                  if (filteredNotifications.isEmpty) {
                    return const SliverFillRemaining(
                      child: EmptyState(
                        icon: Icons.notifications_none,
                        title: AppStrings.noNotifications,
                        message: 'אין התראות חדשות',
                      ),
                    );
                  }

                  return SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          final notification = filteredNotifications[index];
                          return _buildNotificationCard(notification, index);
                        },
                        childCount: filteredNotifications.length,
                      ),
                    ),
                  );
                },
                loading: () => const SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (error, stack) => SliverFillRemaining(
                  child: ErrorDisplay(
                    message: error.toString(),
                    onRetry: () => ref.refresh(notificationsProvider),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(AppNotification notification, int index) {
    final typeData = _getNotificationTypeData(notification.type);

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 300 + (index * 50)),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Dismissible(
        key: Key(notification.id),
        direction: DismissDirection.endToStart,
        background: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppTheme.successColor,
            borderRadius: BorderRadius.circular(16),
          ),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 20),
          child: const Icon(
            Icons.check,
            color: Colors.white,
            size: 32,
          ),
        ),
        onDismissed: (direction) {
          _markAsRead(notification);
        },
        child: Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: notification.isRead ? 2 : 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: notification.isRead
                ? BorderSide.none
                : BorderSide(
                    color: typeData['color'] as Color,
                    width: 2,
                  ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _handleNotificationTap(notification),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: notification.isRead
                    ? Colors.white
                    : (typeData['color'] as Color).withOpacity(0.05),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Mark as read button
                    if (!notification.isRead)
                      IconButton(
                        icon: const Icon(Icons.circle, size: 12),
                        color: typeData['color'] as Color,
                        onPressed: () => _markAsRead(notification),
                        tooltip: AppStrings.markAsRead,
                      )
                    else
                      const SizedBox(width: 48),
                    const SizedBox(width: 8),
                    // Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: notification.isRead
                                  ? FontWeight.normal
                                  : FontWeight.bold,
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notification.message,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.right,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _formatDate(notification.createdAt),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Icon
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: (typeData['color'] as Color).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        typeData['icon'] as IconData,
                        color: typeData['color'] as Color,
                        size: 28,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> _getNotificationTypeData(NotificationType? type) {
    switch (type) {
      case NotificationType.transactionPending:
        return {
          'icon': Icons.pending_actions,
          'color': AppTheme.warningColor,
        };
      case NotificationType.transactionCompleted:
        return {
          'icon': Icons.check_circle,
          'color': AppTheme.successColor,
        };
      case NotificationType.lowStock:
        return {
          'icon': Icons.inventory_2,
          'color': AppTheme.errorColor,
        };
      case NotificationType.deviceAdded:
      case NotificationType.deviceUpdated:
        return {
          'icon': Icons.radio,
          'color': AppTheme.accentColor,
        };
      case NotificationType.systemAlert:
      default:
        return {
          'icon': Icons.info,
          'color': AppTheme.primaryColor,
        };
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        if (difference.inMinutes == 0) {
          return 'כרגע';
        }
        return 'לפני ${difference.inMinutes} דקות';
      }
      return 'לפני ${difference.inHours} שעות';
    } else if (difference.inDays == 1) {
      return 'אתמול';
    } else if (difference.inDays < 7) {
      return 'לפני ${difference.inDays} ימים';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  Future<void> _markAsRead(AppNotification notification) async {
    try {
      await ref
          .read(notificationControllerProvider.notifier)
          .markAsRead(notification.id);
      ref.refresh(notificationsProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppStrings.errorOccurred}: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _markAllAsRead() async {
    try {
      await ref.read(notificationControllerProvider.notifier).markAllAsRead();
      ref.refresh(notificationsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('כל ההתראות סומנו כנקראו'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppStrings.errorOccurred}: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _handleNotificationTap(AppNotification notification) {
    // Mark as read if unread
    if (!notification.isRead) {
      _markAsRead(notification);
    }

    // Navigate based on entity type
    if (notification.entityType == 'transaction' &&
        notification.entityId != null) {
      // TODO: Navigate to transaction detail
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ניווט לתנועה...'),
        ),
      );
    } else if (notification.entityType == 'device' &&
        notification.entityId != null) {
      // TODO: Navigate to device detail
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ניווט למכשיר...'),
        ),
      );
    }
  }
}
