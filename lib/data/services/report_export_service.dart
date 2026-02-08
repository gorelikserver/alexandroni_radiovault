import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:csv/csv.dart';
import '../../domain/entities/device.dart';
import '../../domain/entities/device_allocation.dart';
import '../../domain/entities/transaction.dart';

/// Service for exporting inventory reports to PDF and CSV formats with Hebrew support
class ReportExportService {
  pw.Font? _hebrewFont;
  pw.Font? _hebrewFontBold;

  /// Load Hebrew fonts for PDF generation
  Future<void> _loadHebrewFonts() async {
    if (_hebrewFont == null) {
      final regularFont = await rootBundle.load('assets/fonts/Heebo-Regular.ttf');
      _hebrewFont = pw.Font.ttf(regularFont);
      
      final boldFont = await rootBundle.load('assets/fonts/Heebo-Bold.ttf');
      _hebrewFontBold = pw.Font.ttf(boldFont);
    }
  }

  /// Generate inventory report PDF with Hebrew support
  Future<Uint8List> generateInventoryReportPDF({
    required List<Device> devices,
    required List<DeviceAllocation> allocations,
    String? department,
    DateTime? startDate,
    DateTime? endDate,
    String reportTitle = 'דוח מלאי',
  }) async {
    await _loadHebrewFonts();

    final pdf = pw.Document();

    // Calculate statistics
    final totalDevices = devices.length;
    final totalQuantity = devices.fold<int>(0, (sum, d) => sum + d.totalQuantity);
    final availableQuantity = devices.fold<int>(0, (sum, d) => sum + d.availableQuantity);
    final allocatedQuantity = totalQuantity - availableQuantity;
    final lowStockDevices = devices.where((d) => d.hasLowStock).length;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(
          base: _hebrewFont!,
          bold: _hebrewFontBold!,
        ),
        build: (context) => [
          // Header with logo
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    reportTitle,
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (department != null)
                    pw.Text(
                      'מחלקה: $department',
                      style: const pw.TextStyle(fontSize: 14),
                    ),
                  pw.Text(
                    'תאריך: ${DateTime.now().toString().split(' ')[0]}',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  if (startDate != null || endDate != null)
                    pw.Text(
                      'טווח תאריכים: ${startDate?.toString().split(' ')[0] ?? 'N/A'} - ${endDate?.toString().split(' ')[0] ?? 'N/A'}',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 20),

          // Summary Statistics
          pw.Container(
            padding: const pw.EdgeInsets.all(10),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.grey400),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'סיכום',
                  style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 10),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _buildStatCard('סה"כ סוגי מכשירים', totalDevices.toString()),
                    _buildStatCard('סה"כ יחידות', totalQuantity.toString()),
                    _buildStatCard('זמין', availableQuantity.toString()),
                    _buildStatCard('מוקצה', allocatedQuantity.toString()),
                    _buildStatCard('מלאי נמוך', lowStockDevices.toString()),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Devices Table
          pw.Text(
            'פירוט מכשירים',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            context: context,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey300,
            ),
            cellAlignment: pw.Alignment.centerRight,
            headerAlignment: pw.Alignment.centerRight,
            headers: [
              'מזהה מכשיר',
              'דגם',
              'סה"כ',
              'זמין',
              'מוקצה',
              'מצב',
            ],
            data: devices.map((device) {
              return [
                device.deviceId,
                device.modelType,
                device.totalQuantity.toString(),
                device.availableQuantity.toString(),
                device.allocatedQuantity.toString(),
                device.status.hebrewName,
              ];
            }).toList(),
          ),

          // Allocations section if provided
          if (allocations.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'הקצאות פעילות',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              'סה"כ הקצאות: ${allocations.length}',
              style: const pw.TextStyle(fontSize: 12),
            ),
          ],

          // Footer
          pw.SizedBox(height: 30),
          pw.Divider(),
          pw.Text(
            'נוצר על ידי מערכת ניהול מלאי רדיו - אלכסנדרוני',
            style: const pw.TextStyle(fontSize: 8),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Helper to build stat card for PDF
  pw.Widget _buildStatCard(String label, String value) {
    return pw.Container(
      width: 100,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(fontSize: 8),
            textAlign: pw.TextAlign.center,
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// Generate department allocation report PDF
  Future<Uint8List> generateDepartmentReportPDF({
    required String department,
    required List<Device> devices,
    required List<DeviceAllocation> allocations,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return generateInventoryReportPDF(
      devices: devices,
      allocations: allocations,
      department: department,
      startDate: startDate,
      endDate: endDate,
      reportTitle: 'דוח מלאי מחלקתי',
    );
  }

  /// Generate user inventory report PDF
  Future<Uint8List> generateUserInventoryReportPDF({
    required String userName,
    required String department,
    required List<DeviceAllocation> allocations,
    List<Transaction>? relatedTransactions,
  }) async {
    await _loadHebrewFonts();

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: pw.TextDirection.rtl,
        theme: pw.ThemeData.withFont(
          base: _hebrewFont!,
          bold: _hebrewFontBold!,
        ),
        build: (context) => [
          // Header
          pw.Text(
            'דוח מלאי אישי',
            style: pw.TextStyle(
              fontSize: 24,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Text('משתמש: $userName'),
          pw.Text('מחלקה: $department'),
          pw.Text('תאריך: ${DateTime.now().toString().split(' ')[0]}'),
          pw.SizedBox(height: 20),

          // Allocations Table
          pw.Text(
            'מכשירים מוקצים',
            style: pw.TextStyle(
              fontSize: 16,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            context: context,
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              fontSize: 10,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.grey300,
            ),
            cellAlignment: pw.Alignment.centerRight,
            headerAlignment: pw.Alignment.centerRight,
            headers: [
              'מזהה מכשיר',
              'כמות',
              'תאריך הקצאה',
              'מצב',
              'הערות',
            ],
            data: allocations.map((alloc) {
              return [
                alloc.deviceId,
                alloc.quantity.toString(),
                alloc.allocatedAt.toString().split(' ')[0],
                alloc.status,
                alloc.notes ?? '',
              ];
            }).toList(),
          ),

          // Footer
          pw.SizedBox(height: 30),
          pw.Divider(),
          pw.Text(
            'נוצר על ידי מערכת ניהול מלאי רדיו - אלכסנדרוני',
            style: const pw.TextStyle(fontSize: 8),
            textAlign: pw.TextAlign.center,
          ),
        ],
      ),
    );

    return pdf.save();
  }

  /// Generate CSV export with Hebrew support (UTF-8 BOM)
  String generateInventoryReportCSV({
    required List<Device> devices,
    required List<DeviceAllocation> allocations,
    String? department,
  }) {
    final List<List<dynamic>> rows = [];

    // Add header row
    rows.add([
      'מזהה מכשיר',
      'דגם',
      'יצרן',
      'מספר סידורי',
      'סה"כ כמות',
      'כמות זמינה',
      'כמות מוקצית',
      'רמת מלאי מינימלית',
      'מצב',
      'תאריך יצירה',
    ]);

    // Add device rows
    for (final device in devices) {
      rows.add([
        device.deviceId,
        device.modelType,
        device.manufacturer ?? '',
        device.serialNumber ?? '',
        device.totalQuantity,
        device.availableQuantity,
        device.allocatedQuantity,
        device.minStockLevel,
        device.status.hebrewName,
        device.createdAt.toString().split(' ')[0],
      ]);
    }

    // Convert to CSV with UTF-8 BOM for Excel Hebrew support
    final csvString = const ListToCsvConverter().convert(rows);
    return '\uFEFF$csvString'; // UTF-8 BOM
  }

  /// Generate allocations CSV export
  String generateAllocationsReportCSV({
    required List<DeviceAllocation> allocations,
    String? department,
  }) {
    final List<List<dynamic>> rows = [];

    // Add header row
    rows.add([
      'מזהה הקצאה',
      'מזהה מכשיר',
      'מזהה משתמש',
      'כמות',
      'מחלקה',
      'מצב',
      'תאריך הקצאה',
      'תאריך החזרה',
      'הערות',
    ]);

    // Add allocation rows
    for (final alloc in allocations) {
      rows.add([
        alloc.id,
        alloc.deviceId,
        alloc.userId,
        alloc.quantity,
        alloc.department,
        alloc.status,
        alloc.allocatedAt.toString().split(' ')[0],
        alloc.returnedAt?.toString().split(' ')[0] ?? '',
        alloc.notes ?? '',
      ]);
    }

    // Convert to CSV with UTF-8 BOM
    final csvString = const ListToCsvConverter().convert(rows);
    return '\uFEFF$csvString';
  }

  /// Generate combined report CSV (devices + allocations)
  String generateCombinedReportCSV({
    required List<Device> devices,
    required List<DeviceAllocation> allocations,
    String? department,
  }) {
    final List<List<dynamic>> rows = [];

    // Section 1: Devices
    rows.add(['=== מכשירים ===']);
    rows.add([
      'מזהה מכשיר',
      'דגם',
      'סה"כ',
      'זמין',
      'מוקצה',
      'מצב',
    ]);

    for (final device in devices) {
      rows.add([
        device.deviceId,
        device.modelType,
        device.totalQuantity,
        device.availableQuantity,
        device.allocatedQuantity,
        device.status.hebrewName,
      ]);
    }

    // Empty row separator
    rows.add([]);

    // Section 2: Allocations
    rows.add(['=== הקצאות ===']);
    rows.add([
      'מזהה מכשיר',
      'משתמש',
      'כמות',
      'מחלקה',
      'תאריך הקצאה',
      'מצב',
    ]);

    for (final alloc in allocations) {
      rows.add([
        alloc.deviceId,
        alloc.userId,
        alloc.quantity,
        alloc.department,
        alloc.allocatedAt.toString().split(' ')[0],
        alloc.status,
      ]);
    }

    // Convert to CSV with UTF-8 BOM
    final csvString = const ListToCsvConverter().convert(rows);
    return '\uFEFF$csvString';
  }
}
