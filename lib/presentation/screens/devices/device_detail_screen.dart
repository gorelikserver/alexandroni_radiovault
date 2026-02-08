import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/utils/hebrew_formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/device_provider.dart';
import 'device_status_update_screen.dart';

/// Beautiful device detail screen with animations
class DeviceDetailScreen extends ConsumerWidget {
  const DeviceDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(selectedDeviceProvider);
    final canManage = ref.watch(canManageDevicesProvider);

    if (device == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(AppStrings.devices)),
        body: const Center(child: Text('מכשיר לא נמצא')),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: CustomScrollView(
          slivers: [
            // App bar with gradient
            SliverAppBar(
              expandedHeight: 200,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Theme.of(context).primaryColor,
                        Theme.of(context).primaryColor.withOpacity(0.7),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const SizedBox(height: 40),
                      Hero(
                        tag: 'device-icon-${device.id}',
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Icon(
                            Icons.radio,
                            size: 48,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        device.modelType,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        device.deviceId,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                if (canManage)
                  PopupMenuButton(
                    icon: const Icon(Icons.more_vert),
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            Icon(Icons.edit_note),
                            SizedBox(width: 8),
                            Text('עדכן סטטוס'),
                          ],
                        ),
                        onTap: () {
                          Future.delayed(Duration.zero, () async {
                            final result = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DeviceStatusUpdateScreen(
                                  device: device,
                                ),
                              ),
                            );
                            
                            // Refresh devices if status was updated
                            if (result == true) {
                              ref.read(devicesProvider.notifier).refresh();
                            }
                          });
                        },
                      ),
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            Icon(Icons.edit),
                            SizedBox(width: 8),
                            Text(AppStrings.edit),
                          ],
                        ),
                        onTap: () {
                          // TODO: Navigate to edit form
                        },
                      ),
                      PopupMenuItem(
                        child: const Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text(
                              AppStrings.delete,
                              style: TextStyle(color: Colors.red),
                            ),
                          ],
                        ),
                        onTap: () {
                          // TODO: Show delete confirmation
                        },
                      ),
                    ],
                  ),
              ],
            ),

            // Content
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Status badge
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color:
                                _getStatusColor(device.status).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: _getStatusColor(device.status),
                              width: 2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _getStatusIcon(device.status),
                                color: _getStatusColor(device.status),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                device.status.hebrewName,
                                style: TextStyle(
                                  color: _getStatusColor(device.status),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Quantity cards
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            context,
                            title: AppStrings.totalQuantity,
                            value: '${device.totalQuantity}',
                            icon: Icons.inventory_2,
                            color: Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            title: AppStrings.availableQuantity,
                            value: '${device.availableQuantity}',
                            icon: Icons.check_circle,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            context,
                            title: AppStrings.allocatedQuantity,
                            value: '${device.allocatedQuantity}',
                            icon: Icons.assignment,
                            color: Colors.orange,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Allocation progress
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'אחוז הקצאה',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  textDirection: TextDirection.rtl,
                                ),
                                Text(
                                  '${device.allocationPercentage.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: device.allocationPercentage / 100,
                                minHeight: 12,
                                backgroundColor: Colors.grey[200],
                                valueColor: AlwaysStoppedAnimation(
                                  device.allocationPercentage > 80
                                      ? Colors.red
                                      : device.allocationPercentage > 50
                                          ? Colors.orange
                                          : Colors.green,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Low stock warning
                    if (device.hasLowStock) ...[
                      const SizedBox(height: 16),
                      Card(
                        color: Colors.red.withOpacity(0.1),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.red,
                                size: 32,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      AppStrings.lowStockAlert,
                                      style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                      textDirection: TextDirection.rtl,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'רמת מלאי מינימלי: ${device.minStockLevel}',
                                      style: TextStyle(
                                        color: Colors.red[700],
                                        fontSize: 14,
                                      ),
                                      textDirection: TextDirection.rtl,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // QR Code section
                    _buildSectionTitle(context, 'QR Code'),
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  width: 2,
                                ),
                              ),
                              child: QrImageView(
                                data: device.deviceId,
                                version: QrVersions.auto,
                                size: 200.0,
                                gapless: false,
                                errorStateBuilder: (context, error) {
                                  return const Center(
                                    child: Text(
                                      'שגיאה ביצירת QR Code',
                                      style: TextStyle(color: Colors.red),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              device.deviceId,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'סרוק כדי לגשת למכשיר',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Details section
                    _buildSectionTitle(context, 'פרטים'),
                    const SizedBox(height: 12),
                    _buildDetailCard(
                      context,
                      children: [
                        if (device.manufacturer != null)
                          _buildDetailRow(
                            context,
                            label: AppStrings.manufacturer,
                            value: device.manufacturer!,
                          ),
                        if (device.serialNumber != null)
                          _buildDetailRow(
                            context,
                            label: AppStrings.serialNumber,
                            value: device.serialNumber!,
                          ),
                        if (device.description != null)
                          _buildDetailRow(
                            context,
                            label: AppStrings.description,
                            value: device.description!,
                          ),
                        _buildDetailRow(
                          context,
                          label: AppStrings.minStockLevel,
                          value: '${device.minStockLevel}',
                        ),
                      ],
                    ),

                    // Purchase info
                    if (device.purchaseDate != null ||
                        device.purchasePrice != null) ...[
                      const SizedBox(height: 24),
                      _buildSectionTitle(context, 'מידע רכישה'),
                      const SizedBox(height: 12),
                      _buildDetailCard(
                        context,
                        children: [
                          if (device.purchaseDate != null)
                            _buildDetailRow(
                              context,
                              label: AppStrings.purchaseDate,
                              value: HebrewFormatters.formatDate(
                                  device.purchaseDate!),
                            ),
                          if (device.purchasePrice != null)
                            _buildDetailRow(
                              context,
                              label: AppStrings.purchasePrice,
                              value: HebrewFormatters.formatCurrency(
                                  device.purchasePrice!),
                            ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 24),

                    // Metadata
                    _buildSectionTitle(context, 'מטא-דאטה'),
                    const SizedBox(height: 12),
                    _buildDetailCard(
                      context,
                      children: [
                        _buildDetailRow(
                          context,
                          label: 'נוצר בתאריך',
                          value:
                              HebrewFormatters.formatDateTime(device.createdAt),
                        ),
                        _buildDetailRow(
                          context,
                          label: 'עודכן לאחרונה',
                          value:
                              HebrewFormatters.formatDateTime(device.updatedAt),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
      textDirection: TextDirection.rtl,
    );
  }

  Widget _buildDetailCard(BuildContext context,
      {required List<Widget> children}) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: children,
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              textDirection: TextDirection.rtl,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              textDirection: TextDirection.rtl,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(dynamic status) {
    final statusName = status.toString().split('.').last;
    switch (statusName) {
      case 'active':
        return Colors.green;
      case 'inactive':
        return Colors.grey;
      case 'maintenance':
        return Colors.orange;
      case 'retired':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  IconData _getStatusIcon(dynamic status) {
    final statusName = status.toString().split('.').last;
    switch (statusName) {
      case 'active':
        return Icons.check_circle;
      case 'inactive':
        return Icons.pause_circle;
      case 'maintenance':
        return Icons.build_circle;
      case 'retired':
        return Icons.cancel;
      default:
        return Icons.radio;
    }
  }
}
