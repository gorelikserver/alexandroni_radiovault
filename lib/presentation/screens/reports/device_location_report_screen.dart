import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../domain/entities/device.dart';
import '../../../domain/entities/device_allocation.dart';
import '../../../domain/entities/department.dart';
import '../../providers/device_provider.dart';
import '../../providers/department_provider.dart';
import '../../widgets/hebrew_scaffold.dart';

final activeAllocationsProvider =
    FutureProvider.autoDispose<List<DeviceAllocation>>((ref) async {
  final dataSource = ref.watch(deviceAllocationDataSourceProvider);
  return dataSource.getActiveAllocations();
});

class DeviceLocationReportScreen extends ConsumerWidget {
  const DeviceLocationReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final devicesAsync = ref.watch(devicesProvider);
    final departmentsAsync = ref.watch(departmentsProvider);
    final allocationsAsync = ref.watch(activeAllocationsProvider);

    return HebrewScaffold(
      title: 'דוח מיקום מכשירים',
      actions: [
        IconButton(
          icon: const Icon(Icons.file_download_outlined),
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('ייצוא דוח מיקום אינו זמין עדיין'),
              ),
            );
          },
        ),
      ],
      body: devicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, st) => Center(child: Text('שגיאה: $error')),
        data: (devices) {
          return departmentsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, st) => Center(child: Text('שגיאה: $error')),
            data: (departments) {
              return allocationsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, st) => Center(child: Text('שגיאה: $error')),
                data: (allocations) {
                  return _buildReport(
                    devices: devices,
                    departments: departments,
                    allocations: allocations,
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildReport({
    required List<Device> devices,
    required List<Department> departments,
    required List<DeviceAllocation> allocations,
  }) {
    final departmentDeviceTotals =
        _buildDepartmentDeviceTotals(devices, allocations);

    final storekeeperSummary = _buildStorekeeperSummary(devices, allocations);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final department in departments)
          if (department.isActive)
            _buildDepartmentSection(
              department,
              departmentDeviceTotals[department.id] ?? {},
            ),
        if (storekeeperSummary.isNotEmpty)
          _buildStorekeeperSection(storekeeperSummary),
      ],
    );
  }

  Map<String, Map<Device, int>> _buildDepartmentDeviceTotals(
    List<Device> devices,
    List<DeviceAllocation> allocations,
  ) {
    final devicesById = {for (final device in devices) device.id: device};
    final totals = <String, Map<Device, int>>{};

    for (final allocation in allocations) {
      final departmentId = allocation.departmentId;
      final device = devicesById[allocation.deviceId];
      if (departmentId == null || departmentId.isEmpty || device == null) {
        continue;
      }

      totals.putIfAbsent(departmentId, () => {});
      totals[departmentId]![device] =
          (totals[departmentId]![device] ?? 0) + allocation.quantity;
    }

    return totals;
  }

  Map<Device, int> _buildStorekeeperSummary(
    List<Device> devices,
    List<DeviceAllocation> allocations,
  ) {
    final allocatedTotals = <String, int>{};
    for (final allocation in allocations) {
      allocatedTotals[allocation.deviceId] =
          (allocatedTotals[allocation.deviceId] ?? 0) + allocation.quantity;
    }

    final storekeeperTotals = <Device, int>{};
    for (final device in devices) {
      final allocated = allocatedTotals[device.id] ?? 0;
      final unallocated = device.totalQuantity - allocated;
      if (unallocated > 0) {
        storekeeperTotals[device] = unallocated;
      }
    }

    return storekeeperTotals;
  }

  Widget _buildDepartmentSection(
    Department department,
    Map<Device, int> deviceTotals,
  ) {
    final totalUnits = deviceTotals.values.fold<int>(0, (sum, q) => sum + q);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const Icon(Icons.business),
        title: Text(
          department.name,
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'מכשירים: ${deviceTotals.length} | יחידות: $totalUnits',
          textDirection: TextDirection.rtl,
        ),
        children: [
          if (deviceTotals.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('אין מכשירים במחלקה זו'),
            )
          else
            ...deviceTotals.entries.map((entry) {
              final device = entry.key;
              final quantity = entry.value;
              return ListTile(
                title: Text(
                  device.modelType,
                  textDirection: TextDirection.rtl,
                ),
                subtitle: Text(
                  'מזהה: ${device.deviceId}',
                  textDirection: TextDirection.rtl,
                ),
                trailing: Text(
                  'כמות: $quantity',
                  textDirection: TextDirection.rtl,
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildStorekeeperSection(Map<Device, int> deviceTotals) {
    final totalUnits = deviceTotals.values.fold<int>(0, (sum, q) => sum + q);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ExpansionTile(
        leading: const Icon(Icons.store),
        title: const Text(
          'מחסן (לא מוקצים)',
          textDirection: TextDirection.rtl,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'מכשירים: ${deviceTotals.length} | יחידות: $totalUnits',
          textDirection: TextDirection.rtl,
        ),
        children: [
          ...deviceTotals.entries.map((entry) {
            final device = entry.key;
            final quantity = entry.value;
            return ListTile(
              title: Text(
                device.modelType,
                textDirection: TextDirection.rtl,
              ),
              subtitle: Text(
                'מזהה: ${device.deviceId}',
                textDirection: TextDirection.rtl,
              ),
              trailing: Text(
                'כמות: $quantity',
                textDirection: TextDirection.rtl,
              ),
            );
          }),
        ],
      ),
    );
  }
}
