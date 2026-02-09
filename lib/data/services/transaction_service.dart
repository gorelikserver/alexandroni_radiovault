import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/entities/transaction.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/app_user.dart';
import '../../core/errors/failures.dart';
import '../../core/enums/user_role.dart';
import 'storage_service.dart';
import 'pdf_generator_service.dart';

/// Service for handling complete transaction signature and PDF generation flow
class TransactionService {
  final SupabaseClient _supabase;
  final StorageService _storageService;
  final PDFGeneratorService _pdfService;

  TransactionService(
    this._supabase,
    this._storageService,
    this._pdfService,
  );

  /// Submit a signature for a transaction (atomic)
  /// If any step fails, all changes are rolled back and the transaction
  /// remains in its original state.
  Future<Transaction> submitSignature({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    final String originalStatus = transaction.status.toJson();
    String? uploadedSignatureUrl;
    String? createdSignatureId;

    try {
      print(
          '📝 Submitting signature for transaction ${transaction.transactionNumber}');
      print('   User: $userId, Is Issuer: $isIssuer');

      // 1. Upload signature to storage
      uploadedSignatureUrl = await _storageService.uploadSignature(
        signatureBytes: signatureBytes,
        userId: userId,
        transactionId: transaction.id,
      );

      print('✅ Signature uploaded: $uploadedSignatureUrl');

      // 2. Create signature record in database
      final signatureType = isIssuer ? 'storekeeper' : 'recipient';

      final signatureRecord = await _supabase
          .from('signatures')
          .insert({
            'transaction_id': transaction.id,
            'user_id': userId,
            'signature_url': uploadedSignatureUrl,
            'signature_type': signatureType,
          })
          .select()
          .single();

      createdSignatureId = signatureRecord['id'] as String;
      print('✅ Signature record created: $createdSignatureId');

      // 3. Update transaction with signature ID
      String newStatus;
      if (isIssuer) {
        newStatus = 'pending_receiver';
      } else {
        if (transaction.issuerSignatureId != null) {
          newStatus = 'signatures_complete';
        } else {
          newStatus = 'pending_signatures';
        }
      }

      print(
          '📊 Status update: current="$originalStatus", new="$newStatus"');

      final updateData = <String, dynamic>{
        if (isIssuer)
          'issuer_signature_id': createdSignatureId
        else
          'receiver_signature_id': createdSignatureId,
        'user_signed_at': DateTime.now().toIso8601String(),
        'status': newStatus,
      };

      final updatedTransactionData = await _supabase
          .from('transactions')
          .update(updateData)
          .eq('id', transaction.id)
          .select()
          .single();

      print('✅ Transaction updated with signature');

      // Parse updated transaction
      final updatedTransaction = transaction.copyWith(
        issuerSignatureId:
            updatedTransactionData['issuer_signature_id'] as String?,
        receiverSignatureId:
            updatedTransactionData['receiver_signature_id'] as String?,
        userSignedAt:
            DateTime.parse(updatedTransactionData['user_signed_at'] as String),
      );

      // 4. Check if both signatures are now present
      if (updatedTransaction.hasBothSignatures &&
          updatedTransaction.pdfUrl == null) {
        print('🎉 Both signatures present! Triggering PDF generation...');
        return await _generateTransactionPDF(updatedTransaction);
      }

      return updatedTransaction;
    } catch (e) {
      print('❌ Error submitting signature, rolling back: $e');
      await _rollbackSignatureSubmission(
        transactionId: transaction.id,
        originalStatus: originalStatus,
        signatureId: createdSignatureId,
        signatureUrl: uploadedSignatureUrl,
        isIssuer: isIssuer,
      );
      if (e is ServerFailure) rethrow;
      throw ServerFailure('Failed to submit signature: $e');
    }
  }

  /// Submit a signature with device photo for a transaction (atomic)
  /// If any step fails, all changes are rolled back and the transaction
  /// remains in its original state.
  Future<Transaction> submitSignatureWithPhoto({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required Uint8List photoBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    final String originalStatus = transaction.status.toJson();
    String? uploadedSignatureUrl;
    String? uploadedPhotoUrl;
    String? createdSignatureId;
    String? createdAttachmentId;

    try {
      print(
          '📝 Submitting signature and photo for transaction ${transaction.transactionNumber}');
      print('   User: $userId, Is Issuer: $isIssuer');

      // 1. Upload signature to storage
      uploadedSignatureUrl = await _storageService.uploadSignature(
        signatureBytes: signatureBytes,
        userId: userId,
        transactionId: transaction.id,
      );

      print('✅ Signature uploaded: $uploadedSignatureUrl');

      // 2. Upload device photo to storage
      uploadedPhotoUrl = await _storageService.uploadDevicePhoto(
        photoBytes: photoBytes,
        deviceId: transaction.deviceId,
        transactionId: transaction.id,
      );

      print('✅ Device photo uploaded: $uploadedPhotoUrl');

      // 3. Create signature record in database
      final signatureType = isIssuer ? 'storekeeper' : 'recipient';

      final signatureRecord = await _supabase
          .from('signatures')
          .insert({
            'transaction_id': transaction.id,
            'user_id': userId,
            'signature_url': uploadedSignatureUrl,
            'signature_type': signatureType,
          })
          .select()
          .single();

      createdSignatureId = signatureRecord['id'] as String;
      print('✅ Signature record created: $createdSignatureId');

      // 4. Create attachment record for device photo
      final attachmentRecord = await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': transaction.id,
        'file_name':
            'device_photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
        'file_url': uploadedPhotoUrl,
        'file_type': 'image/jpeg',
        'file_size': photoBytes.length,
        'attachment_category': 'device_photo',
        'uploaded_by': userId,
      }).select().single();

      createdAttachmentId = attachmentRecord['id'] as String;
      print('✅ Device photo attachment record created');

      // 5. Update transaction with signature ID (this is the critical step)
      String newStatus;
      if (isIssuer) {
        newStatus = 'pending_receiver';
      } else {
        if (transaction.issuerSignatureId != null) {
          newStatus = 'signatures_complete';
        } else {
          newStatus = 'pending_signatures';
        }
      }

      print(
          '📊 Status update: current="$originalStatus", new="$newStatus"');

      final updateData = <String, dynamic>{
        if (isIssuer)
          'issuer_signature_id': createdSignatureId
        else
          'receiver_signature_id': createdSignatureId,
        'user_signed_at': DateTime.now().toIso8601String(),
        'status': newStatus,
      };

      final updatedTransactionData = await _supabase
          .from('transactions')
          .update(updateData)
          .eq('id', transaction.id)
          .select()
          .single();

      print('✅ Transaction updated with signature');

      // Parse updated transaction
      final updatedTransaction = transaction.copyWith(
        issuerSignatureId:
            updatedTransactionData['issuer_signature_id'] as String?,
        receiverSignatureId:
            updatedTransactionData['receiver_signature_id'] as String?,
        userSignedAt:
            DateTime.parse(updatedTransactionData['user_signed_at'] as String),
      );

      // 6. Check if both signatures are now present
      if (updatedTransaction.hasBothSignatures &&
          updatedTransaction.pdfUrl == null) {
        print('🎉 Both signatures present! Triggering PDF generation...');
        return await _generateTransactionPDF(updatedTransaction);
      }

      return updatedTransaction;
    } catch (e) {
      print('❌ Error submitting signature with photo, rolling back: $e');
      await _rollbackSignatureWithPhotoSubmission(
        transactionId: transaction.id,
        originalStatus: originalStatus,
        signatureId: createdSignatureId,
        signatureUrl: uploadedSignatureUrl,
        attachmentId: createdAttachmentId,
        photoUrl: uploadedPhotoUrl,
        isIssuer: isIssuer,
      );
      if (e is ServerFailure) rethrow;
      throw ServerFailure('Failed to submit signature: $e');
    }
  }

  /// Rollback a failed signature submission
  Future<void> _rollbackSignatureSubmission({
    required String transactionId,
    required String originalStatus,
    String? signatureId,
    String? signatureUrl,
    required bool isIssuer,
  }) async {
    print('🔄 Rolling back signature submission...');
    try {
      // 1. Restore transaction to original status and clear signature ref
      final rollbackData = <String, dynamic>{
        'status': originalStatus,
      };
      if (isIssuer) {
        rollbackData['issuer_signature_id'] = null;
      } else {
        rollbackData['receiver_signature_id'] = null;
      }
      await _supabase
          .from('transactions')
          .update(rollbackData)
          .eq('id', transactionId);

      // 2. Delete signature record if created
      if (signatureId != null) {
        await _supabase.from('signatures').delete().eq('id', signatureId);
      }

      // 3. Delete uploaded signature file if uploaded
      if (signatureUrl != null) {
        try {
          await _storageService.deleteFile(
              bucket: 'signatures', filePath: signatureUrl);
        } catch (_) {}
      }

      print('✅ Rollback complete - transaction remains in "$originalStatus"');
    } catch (rollbackError) {
      print('⚠️ Rollback partially failed: $rollbackError');
    }
  }

  /// Rollback a failed signature+photo submission
  Future<void> _rollbackSignatureWithPhotoSubmission({
    required String transactionId,
    required String originalStatus,
    String? signatureId,
    String? signatureUrl,
    String? attachmentId,
    String? photoUrl,
    required bool isIssuer,
  }) async {
    print('🔄 Rolling back signature+photo submission...');
    try {
      // 1. Restore transaction to original status and clear signature ref
      final rollbackData = <String, dynamic>{
        'status': originalStatus,
      };
      if (isIssuer) {
        rollbackData['issuer_signature_id'] = null;
      } else {
        rollbackData['receiver_signature_id'] = null;
      }
      await _supabase
          .from('transactions')
          .update(rollbackData)
          .eq('id', transactionId);

      // 2. Delete signature record if created
      if (signatureId != null) {
        await _supabase.from('signatures').delete().eq('id', signatureId);
      }

      // 3. Delete attachment record if created
      if (attachmentId != null) {
        await _supabase.from('attachments').delete().eq('id', attachmentId);
      }

      // 4. Delete uploaded files
      if (signatureUrl != null) {
        try {
          await _storageService.deleteFile(
              bucket: 'signatures', filePath: signatureUrl);
        } catch (_) {}
      }
      if (photoUrl != null) {
        try {
          await _storageService.deleteFile(
              bucket: 'device-photos', filePath: photoUrl);
        } catch (_) {}
      }

      print('✅ Rollback complete - transaction remains in "$originalStatus"');
    } catch (rollbackError) {
      print('⚠️ Rollback partially failed: $rollbackError');
    }
  }

  /// Generate PDF for a transaction (atomic)
  /// Called automatically after both signatures are submitted.
  /// If any step fails, all resources created by this method are cleaned up
  /// and the error is re-thrown so the caller can roll back the signature step.
  Future<Transaction> _generateTransactionPDF(Transaction transaction) async {
    String? uploadedPdfUrl;
    String? createdAttachmentId;
    bool deviceTransferDone = false;
    bool transactionMarkedCompleted = false;
    String? receiverDepartmentId;

    try {
      print(
          '📄 Generating PDF for transaction ${transaction.transactionNumber}');

      // 1. Fetch all required data (read-only, no cleanup needed)
      print('   Fetching transaction data...');

      final deviceData = await _supabase
          .from('devices')
          .select()
          .eq('id', transaction.deviceId)
          .single();

      final issuerData = await _supabase
          .from('users')
          .select()
          .eq('id', transaction.fromUserId!)
          .single();

      final receiverData = await _supabase
          .from('users')
          .select()
          .eq('id', transaction.toUserId)
          .single();

      final issuerSigData = await _supabase
          .from('signatures')
          .select()
          .eq('id', transaction.issuerSignatureId!)
          .single();

      final receiverSigData = await _supabase
          .from('signatures')
          .select()
          .eq('id', transaction.receiverSignatureId!)
          .single();

      print('   ✅ All data fetched');

      // 2. Download signature images (read-only)
      print('   Downloading signature images...');

      final issuerSigBytes = await _storageService.downloadFile(
        bucket: 'signatures',
        filePath: issuerSigData['signature_url'] as String,
      );

      final receiverSigBytes = await _storageService.downloadFile(
        bucket: 'signatures',
        filePath: receiverSigData['signature_url'] as String,
      );

      print('   ✅ Signatures downloaded');

      // 3. Get device photos if any (read-only)
      print('   Fetching device photos...');
      List<Uint8List>? devicePhotos;

      final photoRecords = await _supabase
          .from('attachments')
          .select()
          .eq('entity_type', 'transaction')
          .eq('entity_id', transaction.id)
          .eq('attachment_category', 'device_photo');

      if (photoRecords.isNotEmpty) {
        devicePhotos = [];
        for (final photo in photoRecords) {
          try {
            final photoBytes = await _storageService.downloadFile(
              bucket: 'device-photos',
              filePath: photo['file_url'] as String,
            );
            devicePhotos.add(photoBytes);
          } catch (e) {
            print('   ⚠️  Failed to download photo: $e');
          }
        }
      }

      print('   ✅ Photos fetched (${devicePhotos?.length ?? 0} photos)');

      // 4. Parse entities
      final device = _parseDevice(deviceData);
      final issuer = _parseUser(issuerData);
      final receiver = _parseUser(receiverData);
      receiverDepartmentId = receiver.departmentId;

      // 4.5. Fetch department names if department IDs exist
      String? issuerDepartmentName;
      String? receiverDepartmentName;

      if (issuer.departmentId != null) {
        try {
          final deptData = await _supabase
              .from('departments')
              .select('name')
              .eq('id', issuer.departmentId!)
              .maybeSingle();
          issuerDepartmentName = deptData?['name'] as String?;
        } catch (e) {
          print('   ⚠️  Failed to fetch issuer department name: $e');
        }
      }

      if (receiver.departmentId != null) {
        try {
          final deptData = await _supabase
              .from('departments')
              .select('name')
              .eq('id', receiver.departmentId!)
              .maybeSingle();
          receiverDepartmentName = deptData?['name'] as String?;
        } catch (e) {
          print('   ⚠️  Failed to fetch receiver department name: $e');
        }
      }

      // 5. Generate PDF (in-memory, no cleanup needed)
      print('   Generating PDF document...');

      final pdfBytes = await _pdfService.generateTransactionPDF(
        transaction: transaction,
        device: device,
        issuer: issuer,
        receiver: receiver,
        issuerSignatureBytes: issuerSigBytes,
        receiverSignatureBytes: receiverSigBytes,
        issuerDepartmentName: issuerDepartmentName,
        receiverDepartmentName: receiverDepartmentName,
        devicePhotos: devicePhotos,
      );

      print('   ✅ PDF generated (${pdfBytes.length} bytes)');

      // === Begin mutations (tracked for rollback) ===

      // 6. Upload PDF to storage
      print('   Uploading PDF...');

      uploadedPdfUrl = await _storageService.uploadPDF(
        pdfBytes: pdfBytes,
        transactionNumber: transaction.transactionNumber,
      );

      print('   ✅ PDF uploaded: $uploadedPdfUrl');

      // 7. Create attachment record for PDF
      final attachmentRecord = await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': transaction.id,
        'file_name': 'transaction_${transaction.transactionNumber}.pdf',
        'file_url': uploadedPdfUrl,
        'file_type': 'application/pdf',
        'file_size': pdfBytes.length,
        'attachment_category': 'document',
        'uploaded_by': transaction.fromUserId,
      }).select().single();

      createdAttachmentId = attachmentRecord['id'] as String;
      print('   ✅ PDF attachment record created');

      // 8. Execute device transfer (update inventory and create allocations)
      print('   Executing device transfer...');
      await _executeDeviceTransfer(transaction, receiverDepartmentId);
      deviceTransferDone = true;
      print('   ✅ Device transfer completed');

      // 9. Mark transaction as completed (logical commit point — last critical mutation)
      print('   Updating transaction status...');

      final updatedData = await _supabase
          .from('transactions')
          .update({
            'pdf_url': uploadedPdfUrl,
            'status': 'completed',
            'completed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', transaction.id)
          .select()
          .single();

      transactionMarkedCompleted = true;
      print('   ✅ Transaction marked as completed');

      // 10. Send notifications (non-critical, failure is acceptable)
      print('   Sending notifications...');
      await _createNotifications(transaction, uploadedPdfUrl);

      print('🎉 PDF generation complete!');

      return transaction.copyWith(
        pdfUrl: uploadedPdfUrl,
        completedAt: DateTime.parse(updatedData['completed_at'] as String),
      );
    } catch (e) {
      print('❌ Error generating PDF, rolling back: $e');
      await _rollbackPDFGeneration(
        transaction: transaction,
        pdfUrl: uploadedPdfUrl,
        attachmentId: createdAttachmentId,
        deviceTransferDone: deviceTransferDone,
        transactionMarkedCompleted: transactionMarkedCompleted,
        receiverDepartmentId: receiverDepartmentId,
      );
      if (e is ServerFailure) rethrow;
      throw ServerFailure('PDF generation failed: $e');
    }
  }

  /// Rollback resources created by _generateTransactionPDF
  Future<void> _rollbackPDFGeneration({
    required Transaction transaction,
    String? pdfUrl,
    String? attachmentId,
    required bool deviceTransferDone,
    required bool transactionMarkedCompleted,
    String? receiverDepartmentId,
  }) async {
    print('🔄 Rolling back PDF generation...');
    try {
      // 1. Revert transaction status if it was marked completed
      if (transactionMarkedCompleted) {
        await _supabase.from('transactions').update({
          'pdf_url': null,
          'status': 'signatures_complete',
          'completed_at': null,
        }).eq('id', transaction.id);
      }

      // 2. Reverse device transfer if it was executed
      if (deviceTransferDone) {
        try {
          // Restore available quantity
          final deviceData = await _supabase
              .from('devices')
              .select('available_quantity')
              .eq('id', transaction.deviceId)
              .single();
          final currentAvailable = deviceData['available_quantity'] as int;
          await _supabase.from('devices').update({
            'available_quantity': currentAvailable + transaction.quantity,
            'updated_at': DateTime.now().toIso8601String(),
          }).eq('id', transaction.deviceId);

          // Delete the allocation record created by the transfer
          await _supabase
              .from('device_allocations')
              .delete()
              .eq('device_id', transaction.deviceId)
              .eq('user_id', transaction.toUserId)
              .eq('status', 'active');
        } catch (e) {
          print('   ⚠️ Failed to reverse device transfer: $e');
        }
      }

      // 3. Delete attachment record if created
      if (attachmentId != null) {
        try {
          await _supabase.from('attachments').delete().eq('id', attachmentId);
        } catch (_) {}
      }

      // 4. Delete uploaded PDF if uploaded
      if (pdfUrl != null) {
        try {
          await _storageService.deleteFile(
              bucket: 'documents', filePath: pdfUrl);
        } catch (_) {}
      }

      print('✅ PDF generation rollback complete');
    } catch (rollbackError) {
      print('⚠️ PDF generation rollback partially failed: $rollbackError');
    }
  }

  /// Create notifications for both transaction parties
  Future<void> _createNotifications(
      Transaction transaction, String pdfUrl) async {
    try {
      final notifications = [
        {
          'user_id': transaction.fromUserId,
          'title': 'העברה הושלמה',
          'message':
              'מסמך ה-PDF להעברה ${transaction.transactionNumber} מוכן להורדה',
          'type': 'transaction_completed',
          'entity_type': 'transaction',
          'entity_id': transaction.id,
        },
        {
          'user_id': transaction.toUserId,
          'title': 'העברה הושלמה',
          'message':
              'מסמך ה-PDF להעברה ${transaction.transactionNumber} מוכן להורדה',
          'type': 'transaction_completed',
          'entity_type': 'transaction',
          'entity_id': transaction.id,
        },
      ];

      await _supabase.from('notifications').insert(notifications);

      print('   ✅ Notifications sent');
    } catch (e) {
      print('   ⚠️  Failed to send notifications: $e');
      // Don't throw - notifications are not critical
    }
  }

  /// Helper: Parse device data (simplified)
  Device _parseDevice(Map<String, dynamic> data) {
    // In real app, use DeviceModel.fromJson()
    return Device(
      id: data['id'] as String,
      deviceId: data['device_id'] as String,
      modelType: data['model_type'] as String,
      description: data['description'] as String?,
      manufacturer: data['manufacturer'] as String?,
      serialNumber: data['serial_number'] as String?,
      totalQuantity: data['total_quantity'] as int,
      availableQuantity: data['available_quantity'] as int,
      createdAt: DateTime.parse(data['created_at'] as String),
      updatedAt: DateTime.parse(data['updated_at'] as String),
    );
  }

  /// Helper: Parse user data (simplified)
  AppUser _parseUser(Map<String, dynamic> data) {
    // In real app, use UserModel.fromJson()
    return AppUser(
      id: data['id'] as String,
      email: data['email'] as String,
      fullName: data['full_name'] as String,
      role: UserRole.fromString(data['role'] as String),
      departmentId: data['department_id'] as String?,
      isActive: data['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(data['created_at'] as String),
      updatedAt: DateTime.parse(data['updated_at'] as String),
    );
  }

  /// Execute device transfer by calling database function
  /// This updates device inventory and creates/updates allocations
  Future<void> _executeDeviceTransfer(
    Transaction transaction,
    String? receiverDepartmentId,
  ) async {
    try {
      final now = DateTime.now().toIso8601String();

      // Fetch current available quantity
      final deviceData = await _supabase
          .from('devices')
          .select('available_quantity')
          .eq('id', transaction.deviceId)
          .single();

      final availableQuantity = deviceData['available_quantity'] as int;
      final updatedAvailable = availableQuantity - transaction.quantity;

      if (updatedAvailable < 0) {
        throw ServerFailure('Insufficient available quantity for transfer');
      }

      // Update device quantity
      await _supabase.from('devices').update({
        'available_quantity': updatedAvailable,
        'updated_at': now,
      }).eq('id', transaction.deviceId);

      // Create allocation for the receiver
      await _supabase.from('device_allocations').insert({
        'device_id': transaction.deviceId,
        'user_id': transaction.toUserId,
        'quantity': transaction.quantity,
        'department_id': receiverDepartmentId,
        'status': 'active',
        'allocated_at': now,
        'allocated_by': transaction.fromUserId,
        'notes': transaction.formData?['notes'],
      });

      print(
          '✅ Device transfer completed: ${transaction.quantity} units from ${transaction.fromUserId} to ${transaction.toUserId}');
    } catch (e) {
      print('❌ Error executing device transfer: $e');
      throw ServerFailure('Failed to execute device transfer: $e');
    }
  }

  /// Rollback a transaction and reverse device allocations
  /// Called when transaction is cancelled or rejected
  Future<void> rollbackTransaction(String transactionId) async {
    try {
      print('🔄 Rolling back transaction: $transactionId');

      // 1. Get transaction details
      final transactionData = await _supabase
          .from('transactions')
          .select()
          .eq('id', transactionId)
          .single();

      final status = transactionData['status'] as String;

      // Only rollback if transaction was completed (had inventory changes)
      if (status != 'completed') {
        print(
            '   ℹ️  Transaction not completed, no rollback needed (status: $status)');
        return;
      }

      final deviceId = transactionData['device_id'] as String;
      final fromUserId = transactionData['from_user_id'] as String?;
      final toUserId = transactionData['to_user_id'] as String;
      final quantity = transactionData['quantity'] as int;

      // 2. Reverse device quantity
      print('   Reversing device quantity...');
      await _supabase.from('devices').update({
        'available_quantity': _supabase.rpc('increment_quantity',
            params: {'device_uuid': deviceId, 'amount': quantity}),
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', deviceId);

      // 3. Mark the allocation as returned
      print('   Marking allocation as returned...');
      await _supabase
          .from('device_allocations')
          .update({
            'status': 'returned',
            'returned_at': DateTime.now().toIso8601String(),
            'notes': 'Returned due to transaction cancellation/rejection',
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('device_id', deviceId)
          .eq('user_id', toUserId)
          .isFilter('returned_at', null);

      // 4. Create audit log entry
      await _supabase.from('audit_log').insert({
        'entity_type': 'transaction',
        'entity_id': transactionId,
        'action': 'rollback',
        'changes': {
          'device_id': deviceId,
          'from_user_id': fromUserId,
          'to_user_id': toUserId,
          'quantity': quantity,
          'reason': 'Transaction cancelled/rejected',
        },
        'performed_by': _supabase.auth.currentUser?.id,
      });

      print('✅ Transaction rollback completed');
    } catch (e) {
      print('❌ Error rolling back transaction: $e');
      throw ServerFailure('Failed to rollback transaction: $e');
    }
  }
}
