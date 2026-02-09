import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'zelem_campaign_list_screen.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:html' as html show Blob, Url, AnchorElement;
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/device.dart';
import '../../../domain/entities/device_allocation.dart';
import '../../../data/services/report_export_service.dart';
import '../../providers/device_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/department_provider.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_display.dart';

/// Inventory Report Screen - Shows devices grouped by department
class InventoryReportScreen extends ConsumerStatefulWidget {
  const InventoryReportScreen({super.key});

  @override
  ConsumerState<InventoryReportScreen> createState() =>
      _InventoryReportScreenState();
}

class _InventoryReportScreenState extends ConsumerState<InventoryReportScreen> {
  String? _selectedDepartmentId;
  String _searchQuery = '';
  DateTime? _startDate;
  DateTime? _endDate;
  final _reportExportService = ReportExportService();

  @override
  Widget build(BuildContext context) {
    final devicesAsync = ref.watch(devicesProvider);
    final departmentsAsync = ref.watch(departmentsProvider);

    return HebrewScaffold(
      title: 'דוח מלאי',
      actions: [
        IconButton(
          icon: const Icon(Icons.verified_outlined),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ZelemCampaignListScreen(),
              ),
            );
          },
          tooltip: 'דוח ZELEM',
        ),
        IconButton(
          icon: const Icon(Icons.file_download_outlined),
          onPressed: () {
            _showExportDialog(context);
          },
          tooltip: 'ייצוא דוח',
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          onPressed: () {
            ref.read(devicesProvider.notifier).refresh();
          },
          tooltip: 'רענן',
        ),
      ],
      body: Column(
        children: [
          // Filters section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Column(
              children: [
                // Search bar
                TextField(
                  textDirection: TextDirection.rtl,
                  decoration: InputDecoration(
                    hintText: AppStrings.search,
                    hintTextDirection: TextDirection.rtl,
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (value) {
                    setState(() => _searchQuery = value);
                  },
                ),
                const SizedBox(height: 12),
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
                departmentsAsync.when(
                  data: (departments) {
                    final activeDepartments =
                        departments.where((d) => d.isActive).toList();

                    final validDepartmentId = _selectedDepartmentId != null &&
                            activeDepartments
                                .any((d) => d.id == _selectedDepartmentId)
                        ? _selectedDepartmentId
                        : null;

                    return DropdownButtonFormField<String>(
                      initialValue: validDepartmentId,
                      decoration: InputDecoration(
                        labelText: 'סינון לפי מחלקה',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: [
                        const DropdownMenuItem<String>(
                          value: null,
                          child: Text('כל המחלקות',
                              textDirection: TextDirection.rtl),
                        ),
                        ...activeDepartments.map((dept) {
                          return DropdownMenuItem<String>(
                            value: dept.id,
                            child: Text(dept.name,
                                textDirection: TextDirection.rtl),
                          );
                        }),
                      ],
                      onChanged: (value) {
                        setState(() => _selectedDepartmentId = value);
                      },
                    );
                  },
                  loading: () => const LinearProgressIndicator(),
                  error: (error, stack) => Text(
                    'שגיאה בטעינת מחלקות: $error',
                    style: const TextStyle(color: Colors.red),
                    textDirection: TextDirection.rtl,
                  ),
                ),
              ],
            ),
          ),
          // Report content
          Expanded(
            child: devicesAsync.when(
              data: (devices) {
                // Filter devices
                var filteredDevices = devices.where((device) {
                  final matchesSearch = _searchQuery.isEmpty ||
                      device.modelType
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase()) ||
                      device.deviceId
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                  return matchesSearch;
                }).toList();

                if (filteredDevices.isEmpty) {
                  return const Center(
                    child: Text(
                      'לא נמצאו מכשירים',
                      style: TextStyle(fontSize: 16),
                      textDirection: TextDirection.rtl,
                    ),
                  );
                }

                // Group by status for the report
                final availableDevices = filteredDevices
                    .where((d) => d.isAvailableForAllocation)
                    .toList();
                final allocatedDevices = filteredDevices
                    .where((d) => d.allocatedQuantity > 0)
                    .toList();

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Summary cards
                    _buildSummaryCards(devices.length, availableDevices.length,
                        allocatedDevices.length),
                    const SizedBox(height: 24),

                    // Available inventory section
                    _buildSectionTitle(
                        'מלאי זמין', Icons.check_circle_outline, Colors.green),
                    const SizedBox(height: 12),
                    ...availableDevices
                        .map((device) => _buildDeviceCard(device)),
                    const SizedBox(height: 24),

                    // Allocated devices section
                    _buildSectionTitle('מכשירים מוקצים',
                        Icons.assignment_outlined, Colors.blue),
                    const SizedBox(height: 12),
                    ...allocatedDevices
                        .map((device) => _buildDeviceCard(device)),
                    const SizedBox(height: 24),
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

  Widget _buildSummaryCards(int total, int available, int allocated) {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
              'סה"כ מכשירים', total, Icons.devices, Colors.blue),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
              'זמינים', available, Icons.check_circle, Colors.green),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildSummaryCard(
              'מוקצים', allocated, Icons.assignment, Colors.orange),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(
      String title, int count, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(fontSize: 12),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, IconData icon, Color color) {
    return Row(
      textDirection: TextDirection.rtl,
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
          textDirection: TextDirection.rtl,
        ),
        const Spacer(),
      ],
    );
  }

  Widget _buildDeviceCard(Device device) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      child: ListTile(
        title: Text(
          device.modelType,
          style: const TextStyle(fontWeight: FontWeight.bold),
          textDirection: TextDirection.rtl,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              'מזהה: ${device.deviceId}',
              textDirection: TextDirection.rtl,
            ),
            Text(
              'כמות זמינה: ${device.availableQuantity} / ${device.totalQuantity}',
              textDirection: TextDirection.rtl,
            ),
            if (device.serialNumber != null)
              Text(
                'מ.ס: ${device.serialNumber}',
                textDirection: TextDirection.rtl,
              ),
          ],
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: device.status.color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            Icons.radio,
            color: device.status.color,
          ),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: device.status.color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            device.status.hebrewName,
            style: TextStyle(
              color: device.status.color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            textDirection: TextDirection.rtl,
          ),
        ),
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'ייצוא דוח',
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

      final devices = devicesAsync.value!;
      final allocationsAsync = _selectedDepartmentId != null
          ? ref.read(departmentAllocationsProvider((
              departmentId: _selectedDepartmentId!,
              startDate: _startDate,
              endDate: _endDate,
            )))
          : null;
      final allocations = allocationsAsync?.hasValue == true
          ? allocationsAsync!.value!
          : <DeviceAllocation>[];

      final departmentsAsync = ref.read(departmentsProvider);
      final departmentName = _getDepartmentName(
        departmentsAsync,
        _selectedDepartmentId,
      );

      // Filter devices by search only
      final filteredDevices = devices.where((device) {
        final matchesSearch = _searchQuery.isEmpty ||
            device.modelType.contains(_searchQuery) ||
            (device.serialNumber?.contains(_searchQuery) ?? false);
        return matchesSearch;
      }).toList();

      final pdfBytes = await _reportExportService.generateInventoryReportPDF(
        devices: filteredDevices,
        allocations: allocations,
        startDate: _startDate,
        endDate: _endDate,
        department: departmentName,
      );

      final fileName =
          'inventory_report_${DateTime.now().millisecondsSinceEpoch}.pdf';

      if (kIsWeb) {
        // Web download
        final blob = html.Blob([pdfBytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        // Mobile/Desktop save
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(pdfBytes);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'הדוח נשמר בהצלחה: ${file.path}',
                textDirection: TextDirection.rtl,
              ),
            ),
          );
        }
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

      final devices = devicesAsync.value!;
      final allocationsAsync = _selectedDepartmentId != null
          ? ref.read(departmentAllocationsProvider((
              departmentId: _selectedDepartmentId!,
              startDate: _startDate,
              endDate: _endDate,
            )))
          : null;
      final allocations = allocationsAsync?.hasValue == true
          ? allocationsAsync!.value!
          : <DeviceAllocation>[];

      final departmentsAsync = ref.read(departmentsProvider);
      final departmentName = _getDepartmentName(
        departmentsAsync,
        _selectedDepartmentId,
      );

      // Filter devices by search only
      final filteredDevices = devices.where((device) {
        final matchesSearch = _searchQuery.isEmpty ||
            device.modelType.contains(_searchQuery) ||
            (device.serialNumber?.contains(_searchQuery) ?? false);
        return matchesSearch;
      }).toList();

      final csvString = _reportExportService.generateInventoryReportCSV(
        devices: filteredDevices,
        allocations: allocations,
        department: departmentName,
      );

      final fileName =
          'inventory_report_${DateTime.now().millisecondsSinceEpoch}.csv';

      if (kIsWeb) {
        // Web download
        final bytes = utf8.encode(csvString);
        final blob = html.Blob([bytes]);
        final url = html.Url.createObjectUrlFromBlob(blob);
        final anchor = html.AnchorElement(href: url)
          ..setAttribute('download', fileName)
          ..click();
        html.Url.revokeObjectUrl(url);
      } else {
        // Mobile/Desktop save
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$fileName');
        await file.writeAsString(csvString);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'הדוח נשמר בהצלחה: ${file.path}',
                textDirection: TextDirection.rtl,
              ),
            ),
          );
        }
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

  String? _getDepartmentName(
    AsyncValue<List<dynamic>> departmentsAsync,
    String? departmentId,
  ) {
    if (departmentId == null) return null;

    return departmentsAsync.when(
      data: (departments) {
        for (final department in departments) {
          if (department.id == departmentId) {
            return department.name as String?;
          }
        }
        return null;
      },
      loading: () => null,
      error: (_, __) => null,
    );
  }
}
