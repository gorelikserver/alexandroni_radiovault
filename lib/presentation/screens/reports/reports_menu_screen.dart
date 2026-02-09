import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../providers/auth_provider.dart';
import '../../providers/zelem_provider.dart';
import '../../../core/localization/app_strings.dart';
import 'inventory_report_screen.dart';
import 'device_location_report_screen.dart';
import 'department_report_screen.dart';
import 'zelem_campaign_list_screen.dart';
import 'user_inventory_report_screen.dart';

/// Unified reports menu screen showing available reports based on user role
class ReportsMenuScreen extends ConsumerWidget {
  const ReportsMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final campaignsAsync = ref.watch(campaignsProvider);

    // Count active ZELEM campaigns for badge
    final activeCampaignsCount = campaignsAsync.whenOrNull(
          data: (campaigns) =>
              campaigns.where((c) => c.status == 'active').length,
        ) ??
        0;

    // Define all available reports
    final allReports = [
      // Inventory Reports
      ReportItem(
        title: 'דוח מלאי מלא',
        description: 'סקירה כללית של כל המכשירים והמחלקות',
        icon: Icons.assessment_outlined,
        color: Colors.green,
        allowedRoles: ['admin', 'storekeeper'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const InventoryReportScreen(),
          ),
        ),
      ),
      ReportItem(
        title: 'דוח מיקום מכשירים',
        description: 'מיקום מכשירים לפי מחלקות',
        icon: Icons.location_on_outlined,
        color: Colors.blue,
        allowedRoles: ['admin', 'storekeeper'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const DeviceLocationReportScreen(),
          ),
        ),
      ),
      ReportItem(
        title: 'דוח מחלקות',
        description: 'פילוח מלאי לפי מחלקות עם סינון תאריכים',
        icon: Icons.business_outlined,
        color: Colors.orange,
        allowedRoles: ['admin', 'storekeeper'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const DepartmentReportScreen(),
          ),
        ),
      ),
      // Verification Reports
      ReportItem(
        title: 'דוחות ZELEM - אימות מלאי',
        description: 'ניהול קמפיינים לאימות מלאי משתמשים',
        icon: Icons.verified_outlined,
        color: Colors.teal,
        allowedRoles: ['admin', 'storekeeper'],
        badge:
            activeCampaignsCount > 0 ? activeCampaignsCount.toString() : null,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ZelemCampaignListScreen(),
          ),
        ),
      ),
      // User Reports
      ReportItem(
        title: 'המלאי שלי',
        description: 'צפייה במכשירים המוקצים למחלקה שלי',
        icon: Icons.inventory_outlined,
        color: Colors.purple,
        allowedRoles: ['user'],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const UserInventoryReportScreen(),
          ),
        ),
      ),
    ];

    // Filter reports by user role
    final availableReports = allReports.where((report) {
      return report.allowedRoles.contains(user?.role.name);
    }).toList();

    return HebrewScaffold(
      title: AppStrings.reports,
      body: availableReports.isEmpty
          ? _buildEmptyState()
          : RefreshIndicator(
              onRefresh: () async {
                // Refresh ZELEM campaigns count
                ref.invalidate(campaignsProvider);
              },
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.85,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                ),
                itemCount: availableReports.length,
                itemBuilder: (context, index) {
                  return _ReportCard(report: availableReports[index]);
                },
              ),
            ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.report_off,
            size: 80,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'אין דוחות זמינים',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
            ),
            textDirection: TextDirection.rtl,
          ),
          const SizedBox(height: 8),
          Text(
            'אין לך הרשאות לצפייה בדוחות',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textDirection: TextDirection.rtl,
          ),
        ],
      ),
    );
  }
}

/// Report card widget
class _ReportCard extends StatelessWidget {
  final ReportItem report;

  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: report.onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white,
                report.color.withOpacity(0.05),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon with badge
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: report.color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      report.icon,
                      color: report.color,
                      size: 40,
                    ),
                  ),
                  if (report.badge != null)
                    Positioned(
                      top: -4,
                      right: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          report.badge!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // Title
              Text(
                report.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              // Description
              Expanded(
                child: Text(
                  report.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Report item data class
class ReportItem {
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final List<String> allowedRoles;
  final String? badge;
  final VoidCallback onTap;

  const ReportItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.allowedRoles,
    required this.onTap,
    this.badge,
  });
}
