import 'dart:async';
import 'package:flutter/material.dart';
import '../../data/services/fcm_service.dart'
    if (dart.library.html) '../../data/services/fcm_service_web.dart';

/// Widget that listens to FCM navigation events and handles navigation
class FCMNavigationListener extends StatefulWidget {
  final Widget child;

  const FCMNavigationListener({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<FCMNavigationListener> createState() => _FCMNavigationListenerState();
}

class _FCMNavigationListenerState extends State<FCMNavigationListener> {
  late StreamSubscription<NotificationNavigationData> _subscription;

  @override
  void initState() {
    super.initState();
    _setupNavigationListener();
  }

  void _setupNavigationListener() {
    _subscription = FCMService().navigationStream.listen((data) {
      if (data is NotificationNavigationData) {
        _handleNavigation(data);
      }
    });
  }

  void _handleNavigation(NotificationNavigationData data) {
    if (!mounted) return;

    final context = this.context;
    
    print('🧭 Navigating based on notification type: ${data.type}');

    switch (data.type) {
      case 'transaction_request':
      case 'signature_required':
        _navigateToTransaction(context, data.data);
        break;

      case 'campaign_assigned':
        _navigateToCampaign(context, data.data);
        break;

      case 'low_stock':
        _navigateToDevice(context, data.data);
        break;

      case 'general':
        _navigateToNotifications(context);
        break;

      default:
        print('⚠️ Unknown notification type: ${data.type}');
        _navigateToNotifications(context);
    }
  }

  void _navigateToTransaction(BuildContext context, Map<String, dynamic> data) {
    final transactionId = data['transaction_id'] as String?;
    
    if (transactionId == null) {
      print('⚠️ Transaction ID not found in notification data');
      return;
    }

    // Navigate to transaction detail screen
    Navigator.of(context).pushNamed(
      '/transactions/detail',
      arguments: {'id': transactionId},
    );
  }

  void _navigateToCampaign(BuildContext context, Map<String, dynamic> data) {
    final campaignId = data['campaign_id'] as String?;
    
    if (campaignId == null) {
      print('⚠️ Campaign ID not found in notification data');
      return;
    }

    // Navigate to ZELEM campaign detail screen
    Navigator.of(context).pushNamed(
      '/zelem/campaign',
      arguments: {'id': campaignId},
    );
  }

  void _navigateToDevice(BuildContext context, Map<String, dynamic> data) {
    final deviceId = data['device_id'] as String?;
    
    if (deviceId == null) {
      print('⚠️ Device ID not found in notification data');
      // Navigate to inventory/devices list instead
      Navigator.of(context).pushNamed('/devices');
      return;
    }

    // Navigate to device detail screen
    Navigator.of(context).pushNamed(
      '/devices/detail',
      arguments: {'id': deviceId},
    );
  }

  void _navigateToNotifications(BuildContext context) {
    // Navigate to notifications screen
    Navigator.of(context).pushNamed('/notifications');
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
