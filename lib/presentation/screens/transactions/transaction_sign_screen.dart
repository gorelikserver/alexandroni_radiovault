import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:signature/signature.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/department_provider.dart';

class TransactionSignScreen extends ConsumerStatefulWidget {
  final Transaction transaction;

  const TransactionSignScreen({
    super.key,
    required this.transaction,
  });

  @override
  ConsumerState<TransactionSignScreen> createState() =>
      _TransactionSignScreenState();
}

class _TransactionSignScreenState extends ConsumerState<TransactionSignScreen> {
  final SignatureController _signatureController = SignatureController(
    penStrokeWidth: 3,
    penColor: Colors.black,
    exportBackgroundColor: Colors.white,
  );

  bool _isLoading = false;
  bool _hasSignature = false;

  // Photo attachment
  File? _devicePhoto;
  XFile? _pickedFile;
  bool _hasPhoto = false;

  @override
  void initState() {
    super.initState();
    _signatureController.addListener(() {
      setState(() {
        _hasSignature = _signatureController.isNotEmpty;
      });
    });
  }

  @override
  void dispose() {
    _signatureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  AppTheme.primaryColor.withOpacity(0.1),
                  AppTheme.accentColor.withOpacity(0.05),
                ],
              ),
            ),
          ),
          // Content
          CustomScrollView(
            slivers: [
              // App Bar
              SliverAppBar(
                floating: true,
                pinned: true,
                expandedHeight: 120,
                backgroundColor: AppTheme.primaryColor,
                flexibleSpace: FlexibleSpaceBar(
                  title: const Text(
                    'חתימה על תנועה',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  centerTitle: true,
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppTheme.primaryColor,
                          AppTheme.accentColor,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              // Form
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Transaction Details Card
                      _buildTransactionDetailsCard(),
                      const SizedBox(height: 24),

                      // Signature Card
                      _buildSignatureCard(),
                      const SizedBox(height: 24),

                      // Photo Attachment Card
                      _buildPhotoCard(),
                      const SizedBox(height: 24),

                      // Instructions
                      _buildInstructionsCard(),
                      const SizedBox(height: 24),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _hasSignature ? _clearSignature : null,
                              icon: const Icon(Icons.clear),
                              label: const Text(AppStrings.clearSignature),
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                foregroundColor: AppTheme.errorColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 2,
                            child: ElevatedButton.icon(
                              onPressed: _hasSignature && !_isLoading
                                  ? _submitSignature
                                  : null,
                              icon: const Icon(Icons.check),
                              label: const Text(AppStrings.confirm),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.successColor,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                disabledBackgroundColor: Colors.grey[300],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
          // Loading Overlay
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }

  Widget _buildTransactionDetailsCard() {
    final departmentsAsync = ref.watch(departmentsProvider);
    final departmentName = _getDepartmentName(
      departmentsAsync,
      widget.transaction.departmentId,
    );
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'פרטי התנועה',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _buildDetailRow('מספר תנועה', widget.transaction.transactionNumber),
            const SizedBox(height: 8),
            _buildDetailRow(
                'סוג', widget.transaction.transactionType.hebrewName),
            const SizedBox(height: 8),
            _buildDetailRow('כמות', widget.transaction.quantity.toString()),
            const SizedBox(height: 8),
            _buildDetailRow('מחלקה', departmentName ?? '-'),
          ],
        ),
      ),
    );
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

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '$label:',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _buildSignatureCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.edit_outlined, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  AppStrings.signHere,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: AppTheme.primaryColor, width: 2),
                borderRadius: BorderRadius.circular(12),
                color: Colors.white,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Signature(
                  controller: _signatureController,
                  height: 300,
                  backgroundColor: Colors.white,
                ),
              ),
            ),
            if (!_hasSignature)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'אנא חתום בתיבה לעיל',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructionsCard() {
    return Card(
      elevation: 2,
      color: AppTheme.accentColor.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.lightbulb_outline, color: AppTheme.accentColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'החתימה מאשרת את קבלת המכשיר. אנא הוסף גם תמונה של המכשיר.',
                style: TextStyle(
                  color: Colors.grey[800],
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.camera_alt, color: AppTheme.primaryColor),
                SizedBox(width: 8),
                Text(
                  'תמונת המכשיר',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_pickedFile != null) ...[
              // Show preview
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.primaryColor, width: 2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: kIsWeb
                      ? FutureBuilder<Uint8List>(
                          future: _pickedFile!.readAsBytes(),
                          builder: (context, snapshot) {
                            if (snapshot.hasData) {
                              return Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                              );
                            }
                            return const Center(
                                child: CircularProgressIndicator());
                          },
                        )
                      : Image.file(
                          _devicePhoto!,
                          fit: BoxFit.cover,
                        ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.refresh),
                      label: const Text('החלף תמונה'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _removePhoto,
                      icon: const Icon(Icons.delete),
                      label: const Text('הסר תמונה'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        foregroundColor: AppTheme.errorColor,
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Show upload button
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.grey[300]!,
                    width: 2,
                    style: BorderStyle.solid,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey[50],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _pickImage,
                    borderRadius: BorderRadius.circular(10),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'לחץ להוספת תמונה',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _pickedFile = pickedFile;
          if (!kIsWeb) {
            _devicePhoto = File(pickedFile.path);
          }
          _hasPhoto = true;
        });
      }
    } catch (e) {
      print('Error picking image: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('שגיאה בבחירת תמונה: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  void _removePhoto() {
    setState(() {
      _pickedFile = null;
      _devicePhoto = null;
      _hasPhoto = false;
    });
  }

  void _clearSignature() {
    _signatureController.clear();
  }

  Future<void> _submitSignature() async {
    if (!_hasSignature) {
      _showErrorSnackBar(AppStrings.signatureRequired);
      return;
    }

    if (!_hasPhoto) {
      _showErrorSnackBar('נדרשת תמונה של המכשיר');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Get current user
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      print('📝 Current user: ${currentUser.id} (${currentUser.fullName})');
      print('📝 Transaction: ${widget.transaction.id}');
      print('   From: ${widget.transaction.fromUserId}');
      print('   To: ${widget.transaction.toUserId}');

      // Determine if current user is issuer or receiver
      final bool isIssuer = currentUser.id == widget.transaction.fromUserId;
      final bool isReceiver = currentUser.id == widget.transaction.toUserId;

      if (!isIssuer && !isReceiver) {
        throw Exception('You are not authorized to sign this transaction');
      }

      print('   Role in transaction: ${isIssuer ? "Issuer" : "Receiver"}');

      // Check if user already signed
      if (isIssuer && widget.transaction.hasIssuerSignature) {
        throw Exception('You have already signed this transaction');
      }
      if (isReceiver && widget.transaction.hasReceiverSignature) {
        throw Exception('You have already signed this transaction');
      }

      // Export signature as PNG
      final ui.Image? image = await _signatureController.toImage();
      if (image == null) {
        throw Exception('Failed to export signature');
      }

      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) {
        throw Exception('Failed to convert signature to bytes');
      }

      final Uint8List signatureBytes = byteData.buffer.asUint8List();
      print('✅ Signature exported (${signatureBytes.length} bytes)');

      // Get photo bytes
      final Uint8List photoBytes = await _pickedFile!.readAsBytes();
      print('✅ Photo exported (${photoBytes.length} bytes)');

      // Submit signature and photo using TransactionService
      print('📤 Submitting signature and photo to server...');

      final updatedTransaction = await ref
          .read(transactionControllerProvider.notifier)
          .submitSignatureWithPhoto(
            transaction: widget.transaction,
            signatureBytes: signatureBytes,
            photoBytes: photoBytes,
            userId: currentUser.id,
            isIssuer: isIssuer,
          );

      if (updatedTransaction == null) {
        throw Exception('Failed to submit signature');
      }

      print('✅ Signature and photo submitted successfully');

      if (mounted) {
        // Show success message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isIssuer
                  ? 'החתימה והתמונה נשמרו! ממתין לחתימת המקבל...'
                  : 'החתימה והתמונה נשמרו בהצלחה!',
            ),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 3),
          ),
        );

        // Show additional message if PDF is being generated
        if (updatedTransaction.hasBothSignatures) {
          await Future.delayed(const Duration(milliseconds: 500));
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('🎉 שתי החתימות התקבלו! מייצר PDF...'),
                backgroundColor: Colors.purple,
                duration: Duration(seconds: 5),
              ),
            );
          }
        }

        // Navigate back
        Navigator.of(context).pop(updatedTransaction);
      }
    } catch (e) {
      print('❌ Error submitting signature: $e');
      if (mounted) {
        _showErrorSnackBar('${AppStrings.errorOccurred}: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppTheme.errorColor,
      ),
    );
  }
}
