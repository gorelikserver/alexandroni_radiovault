import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/enums/device_status.dart';
import '../../../core/localization/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/department_provider.dart';
import '../../providers/device_provider.dart';
import '../../widgets/device_card.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_display.dart';
import 'device_detail_screen.dart';
import 'device_form_screen.dart';
import 'qr_scanner_screen.dart';

/// Beautiful device list screen with search and filters
class DeviceListScreen extends ConsumerStatefulWidget {
  const DeviceListScreen({super.key});

  @override
  ConsumerState<DeviceListScreen> createState() => _DeviceListScreenState();
}

class _DeviceListScreenState extends ConsumerState<DeviceListScreen>
    with SingleTickerProviderStateMixin {
  final _searchController = TextEditingController();
  DeviceStatus? _selectedStatus;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _handleSearch(String query) {
    ref.read(devicesProvider.notifier).searchDevices(query);
  }

  void _handleFilterByStatus(DeviceStatus? status) {
    setState(() => _selectedStatus = status);

    if (status == null) {
      ref.read(devicesProvider.notifier).loadDevices();
    } else {
      ref.read(devicesProvider.notifier).filterByStatus(status.name);
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _FilterBottomSheet(
        selectedStatus: _selectedStatus,
        onStatusSelected: (status) {
          Navigator.pop(context);
          _handleFilterByStatus(status);
        },
      ),
    );
  }

  Future<void> _handleRefresh() async {
    await ref.read(devicesProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    // Use user-aware provider that automatically filters by role and department
    final devicesAsync = ref.watch(userDevicesProvider);
    final currentUser = ref.watch(currentUserProvider);
    final canManage = ref.watch(canManageDevicesProvider);
    final departmentsAsync = ref.watch(departmentsProvider);

    String? departmentName;
    if (currentUser?.departmentId != null) {
      departmentName = departmentsAsync.maybeWhen(
        data: (departments) {
          for (final department in departments) {
            if (department.id == currentUser!.departmentId) {
              return department.name;
            }
          }
          return null;
        },
        orElse: () => null,
      );
    }

    // Determine title based on role
    String title = AppStrings.devices;
    if (currentUser != null) {
      if (currentUser.role.canViewAllDepartments) {
        title = 'כל המלאי'; // All Inventory
      } else if (currentUser.departmentId != null) {
        title = departmentName != null
            ? 'מלאי מחלקתי - $departmentName'
            : 'מלאי מחלקתי';
      }
    }

    return HebrewScaffold(
      title: title,
      actions: [
        // QR Scanner button
        IconButton(
          icon: const Icon(Icons.qr_code_scanner),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const QRScannerScreen(),
              ),
            );
          },
          tooltip: 'סרוק QR',
        ),
        // Filter button
        IconButton(
          icon: Badge(
            isLabelVisible: _selectedStatus != null,
            child: const Icon(Icons.filter_list),
          ),
          onPressed: _showFilterBottomSheet,
          tooltip: AppStrings.filter,
        ),
      ],
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              heroTag: 'device_fab',
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const DeviceFormScreen(),
                  ),
                );
                if (result == true) {
                  _handleRefresh();
                }
              },
              icon: const Icon(Icons.add),
              label: const Text(AppStrings.addDevice),
            )
          : null,
      body: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              decoration: InputDecoration(
                hintText: AppStrings.search,
                hintTextDirection: TextDirection.rtl,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _handleSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: _handleSearch,
            ),
          ),

          // Active filter chip
          if (_selectedStatus != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Chip(
                    avatar: const Icon(Icons.filter_list, size: 18),
                    label: Text(_selectedStatus!.hebrewName),
                    onDeleted: () => _handleFilterByStatus(null),
                    deleteIcon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
            ),

          // Devices list
          Expanded(
            child: devicesAsync.when(
              data: (devices) {
                if (devices.isEmpty) {
                  return EmptyStateDisplay(
                    message: _searchController.text.isNotEmpty
                        ? AppStrings.noResults
                        : currentUser?.role.canViewAllDepartments == true
                            ? AppStrings.noDevices
                            : 'אין מכשירים במחלקה זו', // No devices in this department
                    icon: Icons.radio_outlined,
                    action: canManage
                        ? ElevatedButton.icon(
                            onPressed: () async {
                              final result = await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const DeviceFormScreen(),
                                ),
                              );
                              if (result == true) {
                                ref.invalidate(userDevicesProvider);
                              }
                            },
                            icon: const Icon(Icons.add),
                            label: const Text(AppStrings.addDevice),
                          )
                        : null,
                  );
                }

                return FadeTransition(
                  opacity: _fadeAnimation,
                  child: RefreshIndicator(
                    onRefresh: () async {
                      ref.invalidate(userDevicesProvider);
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 80),
                      itemCount: devices.length,
                      itemBuilder: (context, index) {
                        final device = devices[index];
                        return TweenAnimationBuilder<double>(
                          duration: Duration(milliseconds: 300 + (index * 50)),
                          tween: Tween(begin: 0.0, end: 1.0),
                          builder: (context, value, child) {
                            return Transform.translate(
                              offset: Offset(0, 20 * (1 - value)),
                              child: Opacity(
                                opacity: value,
                                child: child,
                              ),
                            );
                          },
                          child: DeviceCard(
                            device: device,
                            onTap: () {
                              ref.read(selectedDeviceProvider.notifier).state =
                                  device;
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) =>
                                      const DeviceDetailScreen(),
                                ),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
              loading: () => const LoadingIndicator(
                message: AppStrings.loading,
              ),
              error: (error, stack) => ErrorDisplay(
                message: error.toString(),
                onRetry: () => ref.read(devicesProvider.notifier).loadDevices(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Filter bottom sheet
class _FilterBottomSheet extends StatelessWidget {
  final DeviceStatus? selectedStatus;
  final Function(DeviceStatus?) onStatusSelected;

  const _FilterBottomSheet({
    required this.selectedStatus,
    required this.onStatusSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.filter_list),
              const SizedBox(width: 12),
              Text(
                AppStrings.filter,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                textDirection: TextDirection.rtl,
              ),
              const Spacer(),
              if (selectedStatus != null)
                TextButton(
                  onPressed: () => onStatusSelected(null),
                  child: const Text('נקה הכל'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),
          Text(
            AppStrings.status,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: DeviceStatus.values.map((status) {
              final isSelected = selectedStatus == status;
              return FilterChip(
                label: Text(status.hebrewName),
                selected: isSelected,
                onSelected: (_) => onStatusSelected(status),
                selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
                checkmarkColor: Theme.of(context).primaryColor,
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
