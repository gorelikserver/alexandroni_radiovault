import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/transaction.dart';
import '../../../core/enums/transaction_status.dart';
import '../../providers/auth_provider.dart';
import '../../providers/device_provider.dart';
import '../../providers/department_provider.dart';
import 'transaction_sign_screen.dart';

class TransactionDetailScreen extends ConsumerStatefulWidget {
  final Transaction transaction;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
  });

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(currentUserProvider);
    final devicesAsync = ref.watch(devicesProvider);
    final departmentsAsync = ref.watch(departmentsProvider);
    final departmentName = _getDepartmentName(
      departmentsAsync,
      widget.transaction.departmentId,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('תנועה ${widget.transaction.transactionNumber}'),
        backgroundColor: AppTheme.primaryColor,
        actions: [
          if (widget.transaction.pdfUrl != null)
            IconButton(
              icon: const Icon(Icons.download),
              tooltip: 'הורד PDF',
              onPressed: () => _downloadPDF(widget.transaction.pdfUrl!),
            ),
        ],
      ),
      floatingActionButton: widget.transaction.pdfUrl != null
          ? FloatingActionButton.extended(
              onPressed: () => _downloadPDF(widget.transaction.pdfUrl!),
              icon: const Icon(Icons.download),
              label: const Text('הורד PDF'),
              backgroundColor: Colors.green,
            )
          : null,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Status Card
                _buildStatusCard(),
                const SizedBox(height: 16),

                // Transaction Info Card
                _buildInfoCard(departmentName),
                const SizedBox(height: 16),

                // Device Info Card
                devicesAsync.when(
                  data: (devices) {
                    try {
                      final device = devices.firstWhere(
                        (d) => d.id == widget.transaction.deviceId,
                      );
                      return _buildDeviceCard(device);
                    } catch (e) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'מכשיר לא נמצא',
                            style: TextStyle(color: Colors.orange),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }
                  },
                  loading: () => const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
                  error: (error, stack) => Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'שגיאה בטעינת מידע מכשיר: $error',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Signatures Card (if available)
                if (widget.transaction.issuerSignatureId != null ||
                    widget.transaction.receiverSignatureId != null)
                  _buildSignaturesCard(),

                const SizedBox(height: 16),

                // PDF Card
                if (widget.transaction.pdfUrl != null) ...[
                  _buildPDFCard(),
                  const SizedBox(height: 16),
                ],

                // Action Buttons
                _buildActionButtons(currentUser),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              widget.transaction.status.color.withOpacity(0.1),
              widget.transaction.status.color.withOpacity(0.05),
            ],
          ),
        ),
        child: Column(
          children: [
            Icon(
              widget.transaction.status.icon,
              size: 48,
              color: widget.transaction.status.color,
            ),
            const SizedBox(height: 12),
            Text(
              widget.transaction.status.hebrewName,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: widget.transaction.status.color,
              ),
            ),
            if (widget.transaction.completedAt != null) ...[
              const SizedBox(height: 8),
              Text(
                'הושלם ב: ${_formatDate(widget.transaction.completedAt!)}',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[600],
                ),
              ),
            ],
            // PDF Status indicator
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: widget.transaction.pdfUrl != null
                    ? Colors.green.withOpacity(0.2)
                    : Colors.orange.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.transaction.pdfUrl != null
                        ? Icons.check_circle
                        : Icons.pending,
                    size: 16,
                    color: widget.transaction.pdfUrl != null
                        ? Colors.green
                        : Colors.orange,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    widget.transaction.pdfUrl != null
                        ? 'PDF זמין להורדה'
                        : 'PDF לא זמין',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: widget.transaction.pdfUrl != null
                          ? Colors.green
                          : Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String? departmentName) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'פרטי התנועה',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 24),
            _buildDetailRow(
              Icons.confirmation_number,
              'מספר תנועה',
              widget.transaction.transactionNumber,
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.category,
              'סוג תנועה',
              widget.transaction.transactionType.hebrewName,
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.confirmation_number,
              'כמות',
              widget.transaction.quantity.toString(),
            ),
            if (departmentName != null) ...[
              const SizedBox(height: 12),
              _buildDetailRow(
                Icons.business,
                'מחלקה',
                departmentName,
              ),
            ],
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.calendar_today,
              'נוצר ב',
              _formatDate(widget.transaction.createdAt),
            ),
            if (widget.transaction.userSignedAt != null) ...[
              const SizedBox(height: 12),
              _buildDetailRow(
                Icons.edit,
                'נחתם ב',
                _formatDate(widget.transaction.userSignedAt!),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDeviceCard(device) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'פרטי המכשיר',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 24),
            _buildDetailRow(
              Icons.devices,
              'דגם',
              device.modelType,
            ),
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.tag,
              'מזהה מכשיר',
              device.deviceId,
            ),
            if (device.serialNumber != null) ...[
              const SizedBox(height: 12),
              _buildDetailRow(
                Icons.numbers,
                'מספר סידורי',
                device.serialNumber!,
              ),
            ],
            if (device.manufacturer != null) ...[
              const SizedBox(height: 12),
              _buildDetailRow(
                Icons.factory,
                'יצרן',
                device.manufacturer!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSignaturesCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'חתימות',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSignatureStatus(
                  'מוסר',
                  widget.transaction.issuerSignatureId != null,
                ),
                _buildSignatureStatus(
                  'מקבל',
                  widget.transaction.receiverSignatureId != null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignatureStatus(String label, bool isSigned) {
    return Column(
      children: [
        Icon(
          isSigned ? Icons.check_circle : Icons.pending,
          size: 48,
          color: isSigned ? Colors.green : Colors.orange,
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isSigned ? 'נחתם' : 'ממתין',
          style: TextStyle(
            fontSize: 14,
            color: isSigned ? Colors.green : Colors.orange,
          ),
        ),
      ],
    );
  }

  Widget _buildPDFCard() {
    return Card(
      elevation: 4,
      color: Colors.green.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _downloadPDF(widget.transaction.pdfUrl!),
        child: const Padding(
          padding: EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'הורד מסמך PDF',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
              SizedBox(width: 12),
              Icon(
                Icons.picture_as_pdf,
                size: 32,
                color: Colors.green,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButtons(currentUser) {
    final canSign =
        widget.transaction.status == TransactionStatus.pendingSignatures ||
            widget.transaction.status == TransactionStatus.pendingReceiver;

    if (!canSign) return const SizedBox.shrink();

    return Column(
      children: [
        if (widget.transaction.status == TransactionStatus.pendingSignatures ||
            (widget.transaction.status == TransactionStatus.pendingReceiver &&
                currentUser?.id == widget.transaction.toUserId)) ...[
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _navigateToSign,
              icon: const Icon(Icons.edit),
              label: const Text(
                'חתום על התנועה',
                style: TextStyle(fontSize: 18),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[700],
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 4),
        Icon(icon, size: 20, color: AppTheme.primaryColor),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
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

  Future<void> _downloadPDF(String pdfUrl) async {
    if (!mounted) return;

    // Show options bottom sheet
    await showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (bottomSheetContext) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'מסמך PDF',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(height: 24),
            ListTile(
              leading: const Icon(Icons.open_in_browser,
                  color: AppTheme.primaryColor),
              title: const Text('פתח בדפדפן'),
              subtitle: const Text('פתח את הקובץ בדפדפן חיצוני'),
              onTap: () {
                Navigator.pop(bottomSheetContext);
                if (mounted) _openInBrowser(pdfUrl);
              },
            ),
            ListTile(
              leading: const Icon(Icons.download, color: Colors.green),
              title: const Text('הורד קובץ'),
              subtitle: const Text('הורד את הקובץ למכשיר'),
              onTap: () {
                Navigator.pop(bottomSheetContext);
                if (mounted) _downloadFile(pdfUrl);
              },
            ),
            ListTile(
              leading: const Icon(Icons.link, color: Colors.blue),
              title: const Text('העתק קישור'),
              subtitle: const Text('העתק את קישור הקובץ'),
              onTap: () {
                Navigator.pop(bottomSheetContext);
                if (mounted) _copyLink(pdfUrl);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openInBrowser(String pdfUrl) async {
    try {
      final uri = Uri.parse(pdfUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('הקובץ נפתח בדפדפן'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('לא ניתן לפתוח את הקובץ'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('שגיאה: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _downloadFile(String pdfUrl) async {
    try {
      setState(() => _isLoading = true);

      // Launch URL with download mode
      final uri = Uri.parse(pdfUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('מוריד את הקובץ...'),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'אישור',
                textColor: Colors.white,
                onPressed: () {},
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('שגיאה בהורדה: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _copyLink(String pdfUrl) async {
    try {
      // Copy to clipboard using a simple approach
      // Note: For production, use clipboard package
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('קישור: $pdfUrl'),
            backgroundColor: Colors.blue,
            duration: const Duration(seconds: 5),
            action: SnackBarAction(
              label: 'סגור',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('שגיאה: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _navigateToSign() async {
    final result = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TransactionSignScreen(
          transaction: widget.transaction,
        ),
      ),
    );

    if (result == true && mounted) {
      Navigator.of(context).pop(true); // Go back and refresh
    }
  }
}
