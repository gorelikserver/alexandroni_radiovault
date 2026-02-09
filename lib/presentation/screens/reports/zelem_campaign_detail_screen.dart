import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../widgets/hebrew_scaffold.dart';
import '../../providers/zelem_provider.dart';
import '../../providers/auth_provider.dart';
import 'zelem_response_screen.dart';

/// Screen displaying campaign details and completion status
class ZelemCampaignDetailScreen extends ConsumerWidget {
  final String campaignId;

  const ZelemCampaignDetailScreen({
    super.key,
    required this.campaignId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaignAsync = ref.watch(campaignByIdProvider(campaignId));
    final statsAsync = ref.watch(campaignStatsProvider(campaignId));
    final responsesAsync = ref.watch(campaignResponsesProvider(campaignId));
    final currentUser = ref.watch(currentUserProvider);

    return HebrewScaffold(
      title: 'פרטי דוח ZELEM',
      actions: [
        if (currentUser?.role.canManageInventory ?? false)
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'סגור דוח',
            onPressed: () => _showCloseDialog(context, ref, campaignId),
          ),
      ],
      body: campaignAsync.when(
        data: (campaign) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(campaignStatsProvider(campaignId));
              ref.invalidate(campaignResponsesProvider(campaignId));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _CampaignHeader(campaign: campaign),
                const SizedBox(height: 16),
                statsAsync.when(
                  data: (stats) => _StatisticsCard(stats: stats),
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (e, s) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('שגיאה בטעינת סטטיסטיקות: $e'),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                responsesAsync.when(
                  data: (responses) {
                    if (responses.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('אין תגובות עדיין'),
                          ),
                        ),
                      );
                    }
                    return _ResponsesList(
                      responses: responses,
                      campaignId: campaignId,
                    );
                  },
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (e, s) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('שגיאה בטעינת תגובות: $e'),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text('שגיאה בטעינת הדוח: $error'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(campaignByIdProvider(campaignId)),
                child: const Text('נסה שוב'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCloseDialog(
      BuildContext context, WidgetRef ref, String campaignId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('סגירת דוח'),
        content: const Text(
            'האם אתה בטוח שברצונך לסגור את הדוח?\nפעולה זו תסמן את הדוח כסגור ולא ניתן יהיה לשנותו.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('סגור דוח'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final controller = ref.read(zelemControllerProvider.notifier);
      final success = await controller.closeCampaign(campaignId);

      if (context.mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('הדוח נסגר בהצלחה')),
          );
          Navigator.pop(context);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('שגיאה בסגירת הדוח')),
          );
        }
      }
    }
  }
}

class _CampaignHeader extends StatelessWidget {
  final dynamic campaign;

  const _CampaignHeader({required this.campaign});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.verified, color: Colors.teal, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    campaign.name,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            if (campaign.description?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(
                campaign.description!,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 16,
                ),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.calendar_today,
                  label:
                      'תאריך יעד: ${_formatDate(campaign.endDate ?? campaign.startDate)}',
                ),
                _InfoChip(
                  icon: Icons.business,
                  label: 'מחלקות: ${campaign.targetDepartments.join(", ")}',
                ),
                if (campaign.canCloseIncomplete)
                  const _InfoChip(
                    icon: Icons.warning_amber,
                    label: 'ניתן לסגור חלקית',
                    color: Colors.orange,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _StatisticsCard extends StatelessWidget {
  final Map<String, dynamic> stats;

  const _StatisticsCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final totalUsers = stats['total_users'] ?? 0;
    final respondedUsers = stats['responded_users'] ?? 0;
    final completionRate = totalUsers > 0
        ? (respondedUsers / totalUsers * 100).toStringAsFixed(1)
        : '0.0';
    final totalDiscrepancies = stats['total_discrepancies'] ?? 0;
    final significantDiscrepancies = stats['significant_discrepancies'] ?? 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.analytics, color: Colors.teal),
                SizedBox(width: 8),
                Text(
                  'סטטיסטיקות',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    label: 'שיעור השלמה',
                    value: '$completionRate%',
                    icon: Icons.pie_chart,
                    color: _getCompletionColor(double.parse(completionRate)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatBox(
                    label: 'תגובות',
                    value: '$respondedUsers/$totalUsers',
                    icon: Icons.people,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatBox(
                    label: 'סה"כ פערים',
                    value: '$totalDiscrepancies',
                    icon: Icons.warning_amber,
                    color:
                        totalDiscrepancies > 0 ? Colors.orange : Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatBox(
                    label: 'פערים משמעותיים (>10%)',
                    value: '$significantDiscrepancies',
                    icon: Icons.error,
                    color: significantDiscrepancies > 0
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getCompletionColor(double percentage) {
    if (percentage >= 80) return Colors.green;
    if (percentage >= 50) return Colors.orange;
    return Colors.red;
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResponsesList extends StatelessWidget {
  final List<dynamic> responses;
  final String campaignId;

  const _ResponsesList({
    required this.responses,
    required this.campaignId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.list, color: Colors.teal),
                SizedBox(width: 8),
                Text(
                  'תגובות משתמשים',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: responses.length,
              separatorBuilder: (context, index) => const Divider(),
              itemBuilder: (context, index) {
                final response = responses[index];
                final hasDiscrepancies = response.totalDiscrepancies > 0;
                final significantDiscrepancy = response.hasMajorDiscrepancies;

                return ListTile(
                  leading: Icon(
                    response.isCompleted ? Icons.check_circle : Icons.pending,
                    color: response.isCompleted ? Colors.green : Colors.orange,
                  ),
                  title: Text(response.userId), // TODO: Show user name
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('מחלקה: ${response.department}'),
                      if (hasDiscrepancies)
                        Text(
                          'פערים: ${response.totalDiscrepancies}${significantDiscrepancy ? ' (משמעותי)' : ''}',
                          style: TextStyle(
                            color: significantDiscrepancy
                                ? Colors.red
                                : Colors.orange,
                            fontWeight: significantDiscrepancy
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                    ],
                  ),
                  trailing: response.isCompleted
                      ? Text(
                          _formatDate(response.completedAt!),
                          style: const TextStyle(fontSize: 12),
                        )
                      : null,
                  onTap: () {
                    // TODO: Navigate to response details
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _InfoChip({
    required this.icon,
    required this.label,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final chipColor = color ?? Colors.grey[700];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: chipColor),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            color: chipColor,
          ),
        ),
      ],
    );
  }
}
