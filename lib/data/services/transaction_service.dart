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

  /// Submit a signature for a transaction
  /// This handles:
  /// 1. Uploading signature to storage
  /// 2. Creating signature record in database
  /// 3. Linking signature to transaction
  /// 4. Triggering PDF generation if both signatures present
  Future<Transaction> submitSignature({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    try {
      print(
          '📝 Submitting signature for transaction ${transaction.transactionNumber}');
      print('   User: $userId, Is Issuer: $isIssuer');

      // 1. Upload signature to storage
      final signatureUrl = await _storageService.uploadSignature(
        signatureBytes: signatureBytes,
        userId: userId,
        transactionId: transaction.id,
      );

      print('✅ Signature uploaded: $signatureUrl');

      // 2. Create signature record in database
      final signatureType = isIssuer ? 'storekeeper' : 'recipient';

      final signatureRecord = await _supabase
          .from('signatures')
          .insert({
            'transaction_id': transaction.id,
            'user_id': userId,
            'signature_url': signatureUrl,
            'signature_type': signatureType,
          })
          .select()
          .single();

      final signatureId = signatureRecord['id'] as String;
      print('✅ Signature record created: $signatureId');

      // 3. Update transaction with signature ID
      // Determine new status based on who's signing and what signatures exist
      String newStatus;
      if (isIssuer) {
        // Issuer signing - always goes to pending_receiver
        newStatus = 'pending_receiver';
      } else {
        // Receiver signing - check if issuer already signed
        if (transaction.issuerSignatureId != null) {
          // Both signatures will be present
          newStatus = 'signatures_complete';
        } else {
          // Receiver signed first, waiting for issuer
          newStatus = 'pending_signatures';
        }
      }

      print(
          '📊 Status update: current="${transaction.status}", new="$newStatus"');
      print(
          '   Issuer signature exists: ${transaction.issuerSignatureId != null}');

      final updateData = <String, dynamic>{
        if (isIssuer)
          'issuer_signature_id': signatureId
        else
          'receiver_signature_id': signatureId,
        'user_signed_at': DateTime.now().toIso8601String(),
        'status': newStatus,
      };

      print('🔧 Update data: $updateData');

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
    } on PostgrestException catch (e) {
      print('❌ Database error submitting signature: ${e.message}');
      throw ServerFailure('Failed to submit signature: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error submitting signature: $e');
      throw ServerFailure('Failed to submit signature: $e');
    }
  }

  /// Submit a signature with device photo for a transaction
  /// This handles:
  /// 1. Uploading signature and photo to storage
  /// 2. Creating signature record and attachment record in database
  /// 3. Linking signature to transaction
  /// 4. Triggering PDF generation if both signatures present
  Future<Transaction> submitSignatureWithPhoto({
    required Transaction transaction,
    required Uint8List signatureBytes,
    required Uint8List photoBytes,
    required String userId,
    required bool isIssuer,
  }) async {
    try {
      print(
          '📝 Submitting signature and photo for transaction ${transaction.transactionNumber}');
      print('   User: $userId, Is Issuer: $isIssuer');

      // 1. Upload signature to storage
      final signatureUrl = await _storageService.uploadSignature(
        signatureBytes: signatureBytes,
        userId: userId,
        transactionId: transaction.id,
      );

      print('✅ Signature uploaded: $signatureUrl');

      // 2. Upload device photo to storage
      final photoUrl = await _storageService.uploadDevicePhoto(
        photoBytes: photoBytes,
        deviceId: transaction.deviceId,
        transactionId: transaction.id,
      );

      print('✅ Device photo uploaded: $photoUrl');

      // 3. Create signature record in database
      final signatureType = isIssuer ? 'storekeeper' : 'recipient';

      final signatureRecord = await _supabase
          .from('signatures')
          .insert({
            'transaction_id': transaction.id,
            'user_id': userId,
            'signature_url': signatureUrl,
            'signature_type': signatureType,
          })
          .select()
          .single();

      final signatureId = signatureRecord['id'] as String;
      print('✅ Signature record created: $signatureId');

      // 4. Create attachment record for device photo
      await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': transaction.id,
        'file_name':
            'device_photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
        'file_url': photoUrl,
        'file_type': 'image/jpeg',
        'file_size': photoBytes.length,
        'attachment_category': 'device_photo',
        'uploaded_by': userId,
      });

      print('✅ Device photo attachment record created');

      // 5. Update transaction with signature ID
      // Determine new status based on who's signing and what signatures exist
      String newStatus;
      if (isIssuer) {
        // Issuer signing - always goes to pending_receiver
        newStatus = 'pending_receiver';
      } else {
        // Receiver signing - check if issuer already signed
        if (transaction.issuerSignatureId != null) {
          // Both signatures will be present
          newStatus = 'signatures_complete';
        } else {
          // Receiver signed first, waiting for issuer
          newStatus = 'pending_signatures';
        }
      }

      print(
          '📊 Status update: current="${transaction.status}", new="$newStatus"');
      print(
          '   Issuer signature exists: ${transaction.issuerSignatureId != null}');

      final updateData = <String, dynamic>{
        if (isIssuer)
          'issuer_signature_id': signatureId
        else
          'receiver_signature_id': signatureId,
        'user_signed_at': DateTime.now().toIso8601String(),
        'status': newStatus,
      };

      print('🔧 Update data: $updateData');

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
    } on PostgrestException catch (e) {
      print('❌ Database error submitting signature: ${e.message}');
      throw ServerFailure('Failed to submit signature: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error submitting signature: $e');
      throw ServerFailure('Failed to submit signature: $e');
    }
  }

  /// Generate PDF for a transaction
  /// Called automatically after both signatures are submitted
  Future<Transaction> _generateTransactionPDF(Transaction transaction) async {
    try {
      print(
          '📄 Generating PDF for transaction ${transaction.transactionNumber}');

      // 1. Fetch all required data
      print('   Fetching transaction data...');

      // Get device info
      final deviceData = await _supabase
          .from('devices')
          .select()
          .eq('id', transaction.deviceId)
          .single();

      // Get issuer info
      final issuerData = await _supabase
          .from('users')
          .select()
          .eq('id', transaction.fromUserId!)
          .single();

      // Get receiver info
      final receiverData = await _supabase
          .from('users')
          .select()
          .eq('id', transaction.toUserId)
          .single();

      // Get issuer signature
      final issuerSigData = await _supabase
          .from('signatures')
          .select()
          .eq('id', transaction.issuerSignatureId!)
          .single();

      // Get receiver signature
      final receiverSigData = await _supabase
          .from('signatures')
          .select()
          .eq('id', transaction.receiverSignatureId!)
          .single();

      print('   ✅ All data fetched');

      // 2. Download signature images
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

      // 3. Get device photos if any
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

      // 4. Parse entities (simplified - in real app use proper entity parsing)
      final device = _parseDevice(deviceData);
      final issuer = _parseUser(issuerData);
      final receiver = _parseUser(receiverData);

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

      // 5. Generate PDF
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

      // 6. Upload PDF to storage
      print('   Uploading PDF...');

      final pdfUrl = await _storageService.uploadPDF(
        pdfBytes: pdfBytes,
        transactionNumber: transaction.transactionNumber,
      );

      print('   ✅ PDF uploaded: $pdfUrl');

      // 7. Update transaction with PDF URL and mark as completed
      print('   Updating transaction status...');

      final updatedData = await _supabase
          .from('transactions')
          .update({
            'pdf_url': pdfUrl,
            'status': 'completed',
            'completed_at': DateTime.now().toIso8601String(),
          })
          .eq('id', transaction.id)
          .select()
          .single();

      print('   ✅ Transaction marked as completed');

      // 8. Execute device transfer (update inventory and create allocations)
      print('   Executing device transfer...');
      await _executeDeviceTransfer(transaction, receiver.departmentId);
      print('   ✅ Device transfer completed');

      // 9. Create attachment record for PDF
      await _supabase.from('attachments').insert({
        'entity_type': 'transaction',
        'entity_id': transaction.id,
        'file_name': 'transaction_${transaction.transactionNumber}.pdf',
        'file_url': pdfUrl,
        'file_type': 'application/pdf',
        'file_size': pdfBytes.length,
        'attachment_category': 'document',
        'uploaded_by': transaction.fromUserId,
      });

      // 10. Send notifications to both parties
      print('   Sending notifications...');

      await _createNotifications(transaction, pdfUrl);

      print('🎉 PDF generation complete!');

      // Return updated transaction
      return transaction.copyWith(
        pdfUrl: pdfUrl,
        completedAt: DateTime.parse(updatedData['completed_at'] as String),
      );
    } catch (e) {
      print('❌ Error generating PDF: $e');

      // Update transaction status to indicate PDF generation failed
      await _supabase.from('transactions').update({
        'status':
            'signatures_complete', // Keep signatures but mark PDF as failed
        'form_data': {
          ...?transaction.formData,
          'pdf_error': e.toString(),
        },
      }).eq('id', transaction.id);

      throw ServerFailure('PDF generation failed: $e');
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
