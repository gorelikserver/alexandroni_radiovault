import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:universal_html/html.dart' as html;

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/report_export_service.dart';
import '../../../domain/entities/device_allocation.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/auth_provider.dart';
import '../../providers/device_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/department_provider.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../widgets/loading_indicator.dart';
import '../../widgets/error_display.dart';

/// User Inventory Report Screen - Shows user's department allocations with transaction history
class UserInventoryReportScreen extends ConsumerStatefulWidget {
  const UserInventoryReportScreen({super.key});

  @override
  ConsumerState<UserInventoryReportScreen> createState() =>
      _UserInventoryReportScreenState();
}

class _UserInventoryReportScreenState
    extends ConsumerState<UserInventoryReportScreen> {
  DateTime? _startDate;
  DateTime? _endDate;
  final _reportExportService = ReportExportService();

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);
    final userDepartmentId = currentUser?.departmentId;
    final departmentsAsync = ref.watch(departmentsProvider);
    final departmentName = _getDepartmentName(
      departmentsAsync,
      userDepartmentId,
    );

    if (userDepartmentId == null) {
      return HebrewScaffold(
        title: 'דוח מלאי אישי',
        body: const ErrorDisplay(message: 'לא נמצא מחלקה למשתמש'),
      );
    }

    final allocationsAsync = ref.watch(departmentAllocationsProvider((
      departmentId: userDepartmentId,
      startDate: null,
      endDate: null,
    )));
    final transactionsAsync = ref.watch(transactionsProvider);

    return HebrewScaffold(
      title: 'דוח מלאי אישי',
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
              ],
            ),
          ),
          // Content
          Expanded(
            child: allocationsAsync.when(
              data: (allocations) {
                // Filter by date range
                final filteredAllocations = allocations.where((allocation) {
                  if (_startDate != null &&
                      allocation.allocatedAt.isBefore(_startDate!)) {
                    return false;
                  }
                  if (_endDate != null) {
                    final checkDate =
                        allocation.returnedAt ?? allocation.allocatedAt;
                    if (checkDate.isAfter(_endDate!)) {
                      return false;
                    }
                  }
                  return true;
                }).toList();

                if (filteredAllocations.isEmpty) {
                  return const Center(
                    child: Text(
                      'אין הקצאות למחלקה זו בטווח התאריכים שנבחר',
                      textDirection: TextDirection.rtl,
                      style: TextStyle(fontSize: 16),
                    ),
                  );
                }

                // Group by device
                final deviceGroups = <String, List<DeviceAllocation>>{};
                for (final allocation in filteredAllocations) {
                  deviceGroups.putIfAbsent(allocation.deviceId, () => []);
                  deviceGroups[allocation.deviceId]!.add(allocation);
                }

                return transactionsAsync.when(
                  data: (transactions) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        // Summary Card
                        _buildSummaryCard(
                          filteredAllocations,
                          departmentName ?? userDepartmentId,
                        ),
                        const SizedBox(height: 24),

                        // Allocations by device
                        ...deviceGroups.entries.map((entry) {
                          return _buildDeviceSection(
                            entry.key,
                            entry.value,
                            transactions,
                          );
                        }),
                      ],
                    );
                  },
                  loading: () => const LoadingIndicator(),
                  error: (error, stack) => ErrorDisplay(
                    message: error.toString(),
                    onRetry: () =>
                        ref.read(transactionsProvider.notifier).refresh(),
                  ),
                );
              },
              loading: () => const LoadingIndicator(),
              error: (error, stack) => ErrorDisplay(
                message: error.toString(),
                onRetry: () => ref.invalidate(departmentAllocationsProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(
      List<DeviceAllocation> allocations, String department) {
    final activeAllocations = allocations.where((a) => a.isActive).toList();
    final totalQuantity =
        activeAllocations.fold<int>(0, (sum, a) => sum + a.quantity);
    final uniqueDevices =
        activeAllocations.map((a) => a.deviceId).toSet().length;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              AppTheme.primaryColor.withOpacity(0.1),
              AppTheme.accentColor.withOpacity(0.1),
            ],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'מלאי מחלקת $department',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem(
                  'סה״כ יחידות',
                  totalQuantity.toString(),
                  Icons.inventory_2_outlined,
                  Colors.blue,
                ),
                _buildSummaryItem(
                  'סוגי מכשירים',
                  uniqueDevices.toString(),
                  Icons.category_outlined,
                  Colors.green,
                ),
                _buildSummaryItem(
                  'הקצאות פעילות',
                  activeAllocations.length.toString(),
                  Icons.assignment_outlined,
                  Colors.orange,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, size: 32, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12),
          textDirection: TextDirection.rtl,
        ),
      ],
    );
  }

  Widget _buildDeviceSection(
    String deviceId,
    List<DeviceAllocation> allocations,
    List<Transaction> transactions,
  ) {
    // Get related transactions
    final relatedTransactions = transactions.where((t) {
      return allocations.any((a) => t.id == a.id);
    }).toList();

    final activeAllocation = allocations.firstWhere((a) => a.isActive,
        orElse: () => allocations.first);
    final totalQuantity = activeAllocation.quantity;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        leading: const Icon(Icons.router, color: AppTheme.primaryColor),
        title: Text(
          'מכשיר: $deviceId',
          textDirection: TextDirection.rtl,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'כמות: $totalQuantity | הקצאות: ${allocations.length}',
          textDirection: TextDirection.rtl,
        ),
        children: [
          const Divider(),
          // Allocations history
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  'היסטוריית הקצאות:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8),
                ...allocations.map((allocation) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (allocation.isReturned)
                          const Icon(Icons.check_circle,
                              color: Colors.green, size: 16),
                        if (allocation.isActive)
                          const Icon(Icons.schedule,
                              color: Colors.orange, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          allocation.allocatedAt.toString().split('.')[0],
                          style: const TextStyle(fontSize: 12),
                        ),
                        const Text(' - '),
                        Text(
                          'כמות: ${allocation.quantity}',
                          style: const TextStyle(fontSize: 12),
                          textDirection: TextDirection.rtl,
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 12),
                const Text(
                  'תנועות קשורות:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 8),
                if (relatedTransactions.isEmpty)
                  const Text(
                    'אין תנועות קשורות',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textDirection: TextDirection.rtl,
                  )
                else
                  ...relatedTransactions.map((transaction) {
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.sync_alt,
                          color: transaction.status.color,
                          size: 20,
                        ),
                        title: Text(
                          transaction.transactionNumber,
                          textDirection: TextDirection.rtl,
                        ),
                        subtitle: Text(
                          '${transaction.status.hebrewName} - ${transaction.transactionType.hebrewName}',
                          textDirection: TextDirection.rtl,
                        ),
                        trailing: Text(
                          transaction.createdAt.toString().split(' ')[0],
                          style: const TextStyle(fontSize: 10),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showExportDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'ייצוא דוח מלאי אישי',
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
      final currentUser = ref.read(currentUserProvider);
      final userDepartmentId = currentUser?.departmentId;
      if (userDepartmentId == null) return;

      final departmentName = _getDepartmentName(
        ref.read(departmentsProvider),
        userDepartmentId,
      );

      final allocationsAsync = ref.read(departmentAllocationsProvider((
        departmentId: userDepartmentId,
        startDate: null,
        endDate: null,
      )));
      if (!allocationsAsync.hasValue) return;

      final allocations = allocationsAsync.value!;

      // Filter by date range
      final filteredAllocations = allocations.where((allocation) {
        if (_startDate != null &&
            allocation.allocatedAt.isBefore(_startDate!)) {
          return false;
        }
        if (_endDate != null) {
          final checkDate = allocation.returnedAt ?? allocation.allocatedAt;
          if (checkDate.isAfter(_endDate!)) {
            return false;
          }
        }
        return true;
      }).toList();

      final pdfBytes =
          await _reportExportService.generateUserInventoryReportPDF(
        allocations: filteredAllocations,
        userName: currentUser?.fullName ?? 'משתמש',
        department: departmentName ?? userDepartmentId,
      );

      final fileName =
          'user_inventory_${DateTime.now().millisecondsSinceEpoch}.pdf';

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
      final currentUser = ref.read(currentUserProvider);
      final userDepartmentId = currentUser?.departmentId;
      if (userDepartmentId == null) return;

      final allocationsAsync = ref.read(departmentAllocationsProvider((
        departmentId: userDepartmentId,
        startDate: null,
        endDate: null,
      )));
      if (!allocationsAsync.hasValue) return;

      final allocations = allocationsAsync.value!;

      // Filter by date range
      final filteredAllocations = allocations.where((allocation) {
        if (_startDate != null &&
            allocation.allocatedAt.isBefore(_startDate!)) {
          return false;
        }
        if (_endDate != null) {
          final checkDate = allocation.returnedAt ?? allocation.allocatedAt;
          if (checkDate.isAfter(_endDate!)) {
            return false;
          }
        }
        return true;
      }).toList();

      final csvString = _reportExportService.generateAllocationsReportCSV(
        allocations: filteredAllocations,
        department: userDepartmentId,
      );

      final fileName =
          'user_inventory_${DateTime.now().millisecondsSinceEpoch}.csv';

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
