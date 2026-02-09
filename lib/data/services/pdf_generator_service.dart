import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart' as intl;
import '../../domain/entities/transaction.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/app_user.dart';
import '../../core/errors/failures.dart';

/// Service for generating PDF documents for transactions
class PDFGeneratorService {
  /// Generate transaction PDF with signatures and photos
  Future<Uint8List> generateTransactionPDF({
    required Transaction transaction,
    required Device device,
    required AppUser issuer,
    required AppUser receiver,
    required Uint8List issuerSignatureBytes,
    required Uint8List receiverSignatureBytes,
    String? issuerDepartmentName,
    String? receiverDepartmentName,
    List<Uint8List>? devicePhotos,
  }) async {
    try {
      final pdf = pw.Document();

      // Hebrew date formatter
      final dateFormat = intl.DateFormat('dd/MM/yyyy HH:mm', 'he_IL');
      final formattedDate = dateFormat.format(transaction.createdAt);

      // Build PDF pages
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          textDirection: pw.TextDirection.rtl,
          build: (context) => [
            // Header
            _buildHeader(transaction, formattedDate),
            pw.SizedBox(height: 20),

            // Transaction Type
            _buildTransactionType(transaction),
            pw.SizedBox(height: 20),

            // Parties Information
            _buildPartiesInfo(
                issuer, receiver, issuerDepartmentName, receiverDepartmentName),
            pw.SizedBox(height: 20),

            // Device Information
            _buildDeviceInfo(device, transaction),
            pw.SizedBox(height: 20),

            // Device Photos (if provided)
            if (devicePhotos != null && devicePhotos.isNotEmpty) ...[
              _buildDevicePhotos(devicePhotos),
              pw.SizedBox(height: 20),
            ],

            // Signatures Section
            _buildSignatures(
              issuerSignatureBytes,
              receiverSignatureBytes,
              issuer,
              receiver,
              transaction,
            ),
            pw.SizedBox(height: 20),

            // Footer
            _buildFooter(transaction),
          ],
        ),
      );

      // Save PDF as bytes
      final bytes = await pdf.save();
      return bytes;
    } catch (e) {
      print('❌ Error generating PDF: $e');
      throw ServerFailure('Failed to generate PDF: $e');
    }
  }

  /// Build PDF header
  pw.Widget _buildHeader(Transaction transaction, String formattedDate) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(20),
      decoration: const pw.BoxDecoration(
        color: PdfColors.blue50,
        borderRadius: pw.BorderRadius.all(pw.Radius.circular(10)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'RADIO DEVICE TRANSFER FORM',
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Transaction #${transaction.transactionNumber}',
            style: const pw.TextStyle(
              fontSize: 14,
              color: PdfColors.blue700,
            ),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            'Date: $formattedDate',
            style: const pw.TextStyle(
              fontSize: 12,
              color: PdfColors.grey700,
            ),
          ),
        ],
      ),
    );
  }

  /// Build transaction type section
  pw.Widget _buildTransactionType(Transaction transaction) {
    final isCheckOut = transaction.transactionType.name == 'transfer' ||
        transaction.transactionType.name == 'allocation';

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'TRANSACTION TYPE:',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Text(
                isCheckOut ? '[X]' : '[ ]',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(width: 5),
              pw.Text(
                'Check-Out (Device Transfer)',
                style: const pw.TextStyle(fontSize: 12),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              pw.Text(
                !isCheckOut ? '[X]' : '[ ]',
                style: pw.TextStyle(
                  fontSize: 16,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(width: 5),
              pw.Text(
                'Check-In (Return to Storage)',
                style: const pw.TextStyle(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Sanitize text to remove Hebrew characters for PDF
  String _sanitizeText(String text) {
    // Remove Hebrew characters (U+0590 to U+05FF)
    return text.replaceAll(RegExp(r'[\u0590-\u05FF]'), '').trim();
  }

  /// Build parties information
  pw.Widget _buildPartiesInfo(
    AppUser issuer,
    AppUser receiver,
    String? issuerDepartmentName,
    String? receiverDepartmentName,
  ) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        // Receiver info
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'RECEIVER:',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue700,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildInfoRow('Name:', _sanitizeText(receiver.fullName)),
                _buildInfoRow('Role:', receiver.role.englishName),
                if (receiverDepartmentName != null)
                  _buildInfoRow(
                      'Department:', _sanitizeText(receiverDepartmentName)),
              ],
            ),
          ),
        ),
        pw.SizedBox(width: 20),
        // Issuer info
        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(15),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'ISSUER:',
                  style: pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue700,
                  ),
                ),
                pw.SizedBox(height: 8),
                _buildInfoRow('Name:', _sanitizeText(issuer.fullName)),
                _buildInfoRow('Role:', issuer.role.englishName),
                if (issuerDepartmentName != null)
                  _buildInfoRow(
                      'Department:', _sanitizeText(issuerDepartmentName)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Build device information
  pw.Widget _buildDeviceInfo(Device device, Transaction transaction) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'DEVICE DETAILS:',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue700,
            ),
          ),
          pw.SizedBox(height: 10),
          _buildInfoRow('Model:', _sanitizeText(device.modelType)),
          _buildInfoRow(
              'Serial Number:', _sanitizeText(device.serialNumber ?? '-')),
          _buildInfoRow('Quantity:', '${transaction.quantity} units'),
          if (device.description != null)
            _buildInfoRow('Description:', _sanitizeText(device.description!)),
        ],
      ),
    );
  }

  /// Build device photos section
  pw.Widget _buildDevicePhotos(List<Uint8List> devicePhotos) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Text(
            'DEVICE PHOTOS:',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Wrap(
            spacing: 10,
            runSpacing: 10,
            children: devicePhotos.take(3).map((photoBytes) {
              return pw.Container(
                width: 150,
                height: 150,
                child: pw.Image(
                  pw.MemoryImage(photoBytes),
                  fit: pw.BoxFit.cover,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  /// Build signatures section
  pw.Widget _buildSignatures(
    Uint8List issuerSignatureBytes,
    Uint8List receiverSignatureBytes,
    AppUser issuer,
    AppUser receiver,
    Transaction transaction,
  ) {
    final dateFormat = intl.DateFormat('dd/MM/yyyy HH:mm', 'he_IL');

    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        color: PdfColors.blue50,
        border: pw.Border.all(color: PdfColors.blue300, width: 2),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'DIGITAL SIGNATURES:',
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue900,
            ),
          ),
          pw.SizedBox(height: 15),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Receiver Signature
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Receiver Signature:',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      height: 100,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(8)),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(receiverSignatureBytes),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      _sanitizeText(receiver.fullName),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      transaction.userSignedAt != null
                          ? dateFormat.format(transaction.userSignedAt!)
                          : '',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(width: 20),
              // Issuer Signature
              pw.Expanded(
                child: pw.Column(
                  children: [
                    pw.Text(
                      'Issuer Signature:',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Container(
                      height: 100,
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(8)),
                      ),
                      child: pw.Image(
                        pw.MemoryImage(issuerSignatureBytes),
                        fit: pw.BoxFit.contain,
                      ),
                    ),
                    pw.SizedBox(height: 5),
                    pw.Text(
                      _sanitizeText(issuer.fullName),
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                    pw.Text(
                      dateFormat.format(transaction.createdAt),
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Build footer
  pw.Widget _buildFooter(Transaction transaction) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400),
        ),
      ),
      child: pw.Column(
        children: [
          if (transaction.formData?['notes'] != null) ...[
            pw.Text(
              'NOTES:',
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              _sanitizeText(transaction.formData!['notes']),
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 10),
          ],
          pw.Text(
            'Generated by Radio Inventory System',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
          pw.Text(
            'Document ID: ${transaction.id}',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey500,
            ),
          ),
        ],
      ),
    );
  }

  /// Helper: Build info row
  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 12,
              color: PdfColors.grey700,
            ),
          ),
          pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
