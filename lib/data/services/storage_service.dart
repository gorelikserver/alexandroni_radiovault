import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../core/errors/failures.dart';

/// Service for handling file uploads to Supabase Storage
class StorageService {
  final SupabaseClient _supabase;
  final _uuid = const Uuid();

  StorageService(this._supabase);

  /// Upload signature image to storage
  /// Returns the public URL of the uploaded signature
  Future<String> uploadSignature({
    required Uint8List signatureBytes,
    required String userId,
    required String transactionId,
  }) async {
    try {
      // Generate unique filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final uniqueId = _uuid.v4().substring(0, 8);
      final fileName =
          'signature_${userId}_${transactionId}_${timestamp}_$uniqueId.png';

      // Upload to signatures bucket
      final path = await _supabase.storage.from('signatures').uploadBinary(
            fileName,
            signatureBytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: false,
            ),
          );

      // Strip bucket prefix if present (e.g., "signatures/file.png" -> "file.png")
      final cleanPath = path.startsWith('signatures/') 
          ? path.substring('signatures/'.length) 
          : path;

      print('✅ Signature uploaded successfully: $cleanPath');
      return cleanPath;
    } on StorageException catch (e) {
      print('❌ Storage error uploading signature: ${e.message}');
      throw ServerFailure('Failed to upload signature: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error uploading signature: $e');
      throw ServerFailure('Failed to upload signature: $e');
    }
  }

  /// Upload device photo to storage
  /// Returns the public URL of the uploaded photo
  Future<String> uploadDevicePhoto({
    required Uint8List photoBytes,
    required String deviceId,
    required String transactionId,
  }) async {
    try {
      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final uniqueId = _uuid.v4().substring(0, 8);
      final fileName =
          'device_${deviceId}_${transactionId}_${timestamp}_$uniqueId.jpg';

      // Upload to device-photos bucket (public bucket)
      final path = await _supabase.storage.from('device-photos').uploadBinary(
            fileName,
            photoBytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      // Strip bucket prefix if present (e.g., "device-photos/file.jpg" -> "file.jpg")
      final cleanPath = path.startsWith('device-photos/') 
          ? path.substring('device-photos/'.length) 
          : path;

      // Get public URL using the clean path
      final url =
          _supabase.storage.from('device-photos').getPublicUrl(cleanPath);

      print('✅ Device photo uploaded successfully: $cleanPath');
      return url;
    } on StorageException catch (e) {
      print('❌ Storage error uploading photo: ${e.message}');
      throw ServerFailure('Failed to upload photo: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error uploading photo: $e');
      throw ServerFailure('Failed to upload photo: $e');
    }
  }

  /// Upload PDF document to storage
  /// Returns the URL of the uploaded PDF
  Future<String> uploadPDF({
    required Uint8List pdfBytes,
    required String transactionNumber,
  }) async {
    try {
      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'transaction_${transactionNumber}_$timestamp.pdf';

      // Upload to documents bucket
      final path = await _supabase.storage.from('documents').uploadBinary(
            fileName,
            pdfBytes,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: false,
            ),
          );

      // Strip bucket prefix if present
      final cleanPath = path.startsWith('documents/') 
          ? path.substring('documents/'.length) 
          : path;

      // Generate a signed URL valid for 1 year (for long-term access)
      final signedUrl = await _supabase.storage
          .from('documents')
          .createSignedUrl(cleanPath, 31536000); // 1 year in seconds

      print('✅ PDF uploaded successfully: $cleanPath');
      return signedUrl;
    } on StorageException catch (e) {
      print('❌ Storage error uploading PDF: ${e.message}');
      throw ServerFailure('Failed to upload PDF: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error uploading PDF: $e');
      throw ServerFailure('Failed to upload PDF: $e');
    }
  }

  /// Get a signed URL for private documents (valid for 1 hour)
  Future<String> getSignedPDFUrl(String filePath) async {
    try {
      // Use the path as-is (it's already the correct storage path)
      final signedUrl = await _supabase.storage
          .from('documents')
          .createSignedUrl(filePath, 3600); // 1 hour expiry

      return signedUrl;
    } on StorageException catch (e) {
      print('❌ Storage error getting signed URL: ${e.message}');
      throw ServerFailure('Failed to get PDF URL: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error getting signed URL: $e');
      throw ServerFailure('Failed to get PDF URL: $e');
    }
  }

  /// Download file bytes from storage
  Future<Uint8List> downloadFile({
    required String bucket,
    required String filePath,
  }) async {
    try {
      // Extract just the filename if a full URL was provided
      String cleanPath = filePath;
      if (filePath.contains('://')) {
        // Full URL - extract the path after the bucket name
        final bucketSegment = '/object/public/$bucket/';
        final signedSegment = '/object/sign/$bucket/';
        if (filePath.contains(bucketSegment)) {
          cleanPath = Uri.decodeFull(
              filePath.split(bucketSegment).last.split('?').first);
        } else if (filePath.contains(signedSegment)) {
          cleanPath = Uri.decodeFull(
              filePath.split(signedSegment).last.split('?').first);
        } else {
          // Try extracting last path segment
          cleanPath = Uri.parse(filePath).pathSegments.last;
        }
      }
      // Also strip bucket prefix if present
      if (cleanPath.startsWith('$bucket/')) {
        cleanPath = cleanPath.substring('$bucket/'.length);
      }

      print('📥 Downloading from bucket "$bucket": $cleanPath');

      final bytes = await _supabase.storage.from(bucket).download(cleanPath);
      print('✅ Downloaded ${bytes.length} bytes');
      return bytes;
    } on StorageException catch (e) {
      print('❌ Storage error downloading file from "$bucket": ${e.message}');
      print('   filePath was: $filePath');
      throw ServerFailure('Failed to download file: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error downloading file: $e');
      throw ServerFailure('Failed to download file: $e');
    }
  }

  /// Delete file from storage
  Future<void> deleteFile({
    required String bucket,
    required String filePath,
  }) async {
    try {
      // Use the path as-is (it's already the correct storage path)
      await _supabase.storage.from(bucket).remove([filePath]);

      print('✅ File deleted successfully: $filePath');
    } on StorageException catch (e) {
      print('❌ Storage error deleting file: ${e.message}');
      throw ServerFailure('Failed to delete file: ${e.message}');
    } catch (e) {
      print('❌ Unexpected error deleting file: $e');
      throw ServerFailure('Failed to delete file: $e');
    }
  }

  /// Get storage statistics
  Future<Map<String, dynamic>> getStorageStats() async {
    try {
      // This would need to be implemented with a Supabase function
      // For now, return empty stats
      return {
        'total_files': 0,
        'total_size_bytes': 0,
      };
    } catch (e) {
      print('❌ Error getting storage stats: $e');
      return {};
    }
  }
}
