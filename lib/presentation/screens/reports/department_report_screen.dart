import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:html' as html show Blob, Url, AnchorElement;

import '../../../core/constants/app_constants.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/report_export_service.dart';
import '../../../domain/entities/device_allocation.dart';
import '../../../domain/entities/device.dart';
import '../../providers/device_provider.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_display.dart';

/// Department Report Screen - Admin/Storekeeper view with per-department breakdown
class DepartmentReportScreen extends ConsumerStatefulWidget {
  const DepartmentReportScreen({super.key});

  @override
  ConsumerState<DepartmentReportScreen> createState() =>
      _DepartmentReportScreenState();
}

class _DepartmentReportScreenState
    extends ConsumerState<DepartmentReportScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  String? _selectedDepartment;
  final _reportExportService = ReportExportService();

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(devicesProvider);

    return HebrewScaffold(
      title: 'דוח מחלקות',
      actions: [
        IconButton(
          icon: const Icon(Icons.file_download_outlined),
          onPressed: () => _showExportDialog(context),
          tooltip: 'ייצא דוח',
        ),
      ],
      body: Column(
        children: [
          // Filters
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Date range filters
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _startDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _startDate = date);
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'מתאריך',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            suffixIcon: _startDate != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      setState(() => _startDate = null);
                                    },
                                  )
                                : null,
                          ),
                          child: Text(
                            _startDate?.toString().split(' ')[0] ?? 'בחר תאריך',
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: _endDate ?? DateTime.now(),
                            firstDate: DateTime(2020),
                            lastDate: DateTime.now(),
                          );
                          if (date != null) {
                            setState(() => _endDate = date);
                          }
                        },
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'עד תאריך',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.white,
                            suffixIcon: _endDate != null
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      setState(() => _endDate = null);
                                    },
                                  )
                                : null,
                          ),
                          child: Text(
                            _endDate?.toString().split(' ')[0] ?? 'בחר תאריך',
                            textDirection: TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Department filter
                DropdownButtonFormField<String>(
                  value: _selectedDepartment,
                  decoration: InputDecoration(
                    labelText: 'מחלקה',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text(
                        'כל המחלקות',
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                    ...AppConstants.departments.map((dept) {
                      return DropdownMenuItem(
                        value: dept,
                        child: Text(
                          dept,
                          textDirection: TextDirection.rtl,
                        ),
                      );
                    }),
                  ],
                  onChanged: (value) {
                    setState(() => _selectedDepartment = value);
                  },
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: devicesAsync.when(
              data: (devices) {
                // Filter devices
                var filteredDevices = devices;
                if (_selectedDepartment != null) {
                  filteredDevices = devices
                      .where((d) => d.department == _selectedDepartment)
                      .toList();
                }

                // Group devices - since Device doesn't have department, show all as single list
                // Department filtering happens through allocations
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // System-wide summary
                    _buildSystemSummaryCard(filteredDevices),
                    const SizedBox(height: 24),

                    // All devices list
                    _buildAllDevicesSection(filteredDevices),
                  ],
                );
              },
              loading: () => const LoadingIndicator(),
              error: (error, stack) => ErrorDisplay(
                message: error.toString(),
                onRetry: () => ref.read(devicesProvider.notifier).refresh(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSystemSummaryCard(List<Device> devices) {
    final totalQuantity = devices.fold<int>(0, (sum, d) => sum + d.totalQuantity);
    final totalAllocated =
        devices.fold<int>(0, (sum, d) => sum + d.allocatedQuantity);
    final totalAvailable = totalQuantity - totalAllocated;

    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              AppTheme.primaryColor.withOpacity(0.15),
              AppTheme.accentColor.withOpacity(0.15),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'סיכום כללי',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.spaceAround,
              children: [
                _buildMetricCard(
                  'סה״כ מכשירים',
                  devices.length.toString(),
                  Icons.devices_outlined,
                  Colors.purple,
                ),
                _buildMetricCard(
                  'סה״כ יחידות',
                  totalQuantity.toString(),
                  Icons.inventory_2_outlined,
                  Colors.blue,
                ),
                _buildMetricCard(
                  'מוקצות',
                  totalAllocated.toString(),
                  Icons.assignment_outlined,
                  Colors.orange,
                ),
                _buildMetricCard(
                  'זמינות',
                  totalAvailable.toString(),
                  Icons.check_circle_outlined,
                  Colors.green,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllDevicesSection(List<Device> devices) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'כל המכשירים',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 16),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: devices.length,
              itemBuilder: (context, index) {
                final device = devices[index];
                return ListTile(
                  dense: true,
                  leading: Icon(
                    Icons.router,
                    color: device.status.color,
                  ),
                  title: Text(
                    device.modelType,
                    textDirection: TextDirection.rtl,
                  ),
                  subtitle: Text(
                    'מזהה: ${device.serialNumber ?? device.deviceId}',
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 12),
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'כמות: ${device.totalQuantity}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        'מוקצה: ${device.allocatedQuantity}',
                        style: TextStyle(
                          fontSize: 10,
                          color: device.allocatedQuantity > 0
                              ? Colors.orange
                              : Colors.grey,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
      String label, String value, IconData icon, Color color) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentSection(String department, List<Device> devices) {
    final totalQuantity = devices.fold<int>(0, (sum, d) => sum + d.totalQuantity);
    final totalAllocated =
        devices.fold<int>(0, (sum, d) => sum + d.allocatedQuantity);
    final totalAvailable = totalQuantity - totalAllocated;
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, size: 32, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentSection(String department, List<Device> devices) {
    final totalQuantity = devices.fold<int>(0, (sum, d) => sum + d.totalQuantity);
    final totalAllocated =
        devices.fold<int>(0, (sum, d) => sum + d.allocatedQuantity);
    final totalAvailable = totalQuantity - totalAllocated;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: const Icon(Icons.business, color: AppTheme.primaryColor),
        title: Text(
          department,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        subtitle: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _buildChip('זמין: $totalAvailable', Colors.green),
            const SizedBox(width: 8),
            _buildChip('מוקצה: $totalAllocated', Colors.orange),
            const SizedBox(width: 8),
            _buildChip('סה״כ: $totalQuantity', Colors.blue),
          ],
        ),
        children: [
          const Divider(),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: devices.length,
            itemBuilder: (context, index) {
              final device = devices[index];
              return ListTile(
                dense: true,
                leading: Icon(
                  Icons.router,
                  color: device.status.color,
                ),
                title: Text(
                  device.modelType,
                  textDirection: TextDirection.rtl,
                ),
                subtitle: Text(
                  'מזהה: ${device.serialNumber ?? device.deviceId}',
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'כמות: ${device.totalQuantity}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'מוקצה: ${device.allocatedQuantity}',
                      style: TextStyle(
                        fontSize: 10,
                        color: device.allocatedQuantity > 0
                            ? Colors.orange
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          color: color,
          fontWeight: FontWeight.bold,
        ),
        textDirection: TextDirection.rtl,
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'ייצוא דוח מחלקות',
          textDirection: TextDirection.rtl,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text(
                'ייצא ל-PDF',
                textDirection: TextDirection.rtl,
              ),
              onTap: () {
                Navigator.pop(context);
                _exportToPDF();
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text(
                'ייצא ל-CSV',
                textDirection: TextDirection.rtl,
              ),
              onTap: () {
                Navigator.pop(context);
                _exportToCSV();
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(AppStrings.cancel),
          ),
        ],
      ),
    );
  }

  void _exportToPDF() async {
    try {
      final devicesAsync = ref.read(devicesProvider);
      if (!devicesAsync.hasValue) return;

      var devices = devicesAsync.value!;
      if (_selectedDepartment != null) {
        devices = devices
            .where((d) => d.department == _selectedDepartment)
            .toList();
      }

      // Get allocations for the selected department
      final allocationsAsync = _selectedDepartment != null
          ? ref.read(departmentAllocationsProvider(_selectedDepartment))
          : null;
      final allocations =
          allocationsAsync?.hasValue == true ? allocationsAsync!.value! : <DeviceAllocation>[];

      final pdfBytes = await _reportExportService.generateInventoryReportPDF(
        devices: devices,
        allocations: allocations,
        startDate: _startDate,
        endDate: _endDate,
        department: _selectedDepartment,
      );

      final fileName =
          'department_report_${DateTime.now().millisecondsSinceEpoch}.pdf';

      if (kIsWeb) {
        final blob = html.Blob([pdfBytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(pdfBytes);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'דוח PDF ייוצא בהצלחה',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'שגיאה בייצוא PDF: $e',
              textDirection: TextDirection.rtl,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _exportToCSV() async {
    try {
      final devicesAsync = ref.read(devicesProvider);
      if (!devicesAsync.hasValue) return;

      var devices = devicesAsync.value!;
      if (_selectedDepartment != null) {
        devices = devices
            .where((d) => d.department == _selectedDepartment)
            .toList();
      }

      // Get allocations for the selected department
      final allocationsAsync = _selectedDepartment != null
          ? ref.read(departmentAllocationsProvider(_selectedDepartment))
          : null;
      final allocations =
          allocationsAsync?.hasValue == true ? allocationsAsync!.value! : <DeviceAllocation>[];

      final csvString = await _reportExportService.generateCombinedReportCSV(
        devices: devices,
        allocations: allocations,
        startDate: _startDate,
        endDate: _endDate,
        department: _selectedDepartment,
      );

      final fileName =
          'department_report_${DateTime.now().millisecondsSinceEpoch}.csv';

      if (kIsWeb) {
        final bytes = utf8.encode(csvString);
        final blob = html.Blob([bytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsString(csvString);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'דוח CSV ייוצא בהצלחה',
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'שגיאה בייצוא CSV: $e',
              textDirection: TextDirection.rtl,
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
