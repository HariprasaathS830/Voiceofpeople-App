import 'dart:io';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/voter_model.dart';

class PdfService {
  static Future<void> generateAndPreviewVerificationPdf(
    Voter voter,
    BuildContext context,
  ) async {
    final pdf = pw.Document();

    // Generate PDF content
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header with verification badge
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  gradient: const pw.LinearGradient(
                    colors: [
                      PdfColor.fromInt(0xFFAA0000),
                      PdfColor.fromInt(0xFFFFD700),
                    ],
                  ),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Column(
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.center,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.white,
                            shape: pw.BoxShape.circle,
                          ),
                          child: pw.Icon(
                            pw.IconData(0xe86c), // check_circle icon code
                            color: PdfColor.fromInt(0xFF4CAF50),
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 12),
                    pw.Text(
                      'VOTER VERIFICATION CERTIFICATE',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Status: VERIFIED',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              // Verification Info Box
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFF0F9FF),
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(
                    color: PdfColor.fromInt(0xFF1565C0),
                    width: 2,
                  ),
                ),
                child: pw.Row(
                  children: [
                    pw.Icon(
                      pw.IconData(0xe88e), // info icon code
                      color: PdfColor.fromInt(0xFF1565C0),
                      size: 24,
                    ),
                    pw.SizedBox(width: 12),
                    pw.Expanded(
                      child: pw.Text(
                        'This certificate confirms that the voter details below have been verified in the electoral roll database.',
                        style: pw.TextStyle(
                          fontSize: 12,
                          color: PdfColor.fromInt(0xFF1565C0),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 30),

              // Voter Details Section
              pw.Text(
                'VOTER DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColor.fromInt(0xFF1A1A1A),
                ),
              ),

              pw.SizedBox(height: 16),

              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(
                    color: PdfColor.fromInt(0xFFE0E0E0),
                    width: 1,
                  ),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    _buildDetailRow('Name', voter.name),
                    pw.SizedBox(height: 12),
                    _buildDetailRow('Voter ID', voter.voterId ?? 'N/A'),
                    pw.SizedBox(height: 12),
                    _buildDetailRow('House Number', voter.houseNumber ?? 'N/A'),
                    pw.SizedBox(height: 12),
                    _buildDetailRow(
                      'Guardian Name',
                      voter.guardianName ?? 'N/A',
                    ),
                    if (voter.relation != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow('Relation', voter.relation!),
                    ],
                    if (voter.age != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow('Age', voter.age.toString()),
                    ],
                    if (voter.gender != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow('Gender', voter.gender!),
                    ],
                    if (voter.constituencyName != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow(
                        'Constituency',
                        voter.constituencyName!,
                      ),
                    ],
                    if (voter.sectionNo != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow('Section No', voter.sectionNo!),
                    ],
                    if (voter.serialNo != null) ...[
                      pw.SizedBox(height: 12),
                      _buildDetailRow('Serial No', voter.serialNo!),
                    ],
                  ],
                ),
              ),

              pw.Spacer(),

              // Footer
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFFF5F5F5),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'Verification Date:',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColor.fromInt(0xFF666666),
                          ),
                        ),
                        pw.Text(
                          DateFormat('dd MMM yyyy, hh:mm a')
                              .format(DateTime.now()),
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromInt(0xFF1A1A1A),
                          ),
                        ),
                      ],
                    ),
                    pw.SizedBox(height: 8),
                    pw.Divider(color: PdfColor.fromInt(0xFFE0E0E0)),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Note: This is a digitally generated verification certificate. This document confirms the verification status at the time of generation.',
                      style: pw.TextStyle(
                        fontSize: 9,
                        color: PdfColor.fromInt(0xFF666666),
                        fontStyle: pw.FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 16),

              // Generated by footer
              pw.Center(
                child: pw.Text(
                  'Generated by Voice of People - Voter Verification System',
                  style: pw.TextStyle(
                    fontSize: 9,
                    color: PdfColor.fromInt(0xFF999999),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    // Show print preview dialog
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Voter_Verification_${voter.voterId ?? "certificate"}.pdf',
    );
  }

  static pw.Widget _buildDetailRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 140,
          child: pw.Text(
            '$label:',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromInt(0xFF666666),
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.normal,
              color: PdfColor.fromInt(0xFF1A1A1A),
            ),
          ),
        ),
      ],
    );
  }

  // Alternative method to save PDF to device storage
  static Future<File> saveVerificationPdfToDevice(Voter voter) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF4CAF50),
                  borderRadius: pw.BorderRadius.circular(12),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(
                      'VOTER VERIFIED',
                      style: pw.TextStyle(
                        fontSize: 24,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 30),
              pw.Text(
                'VOTER DETAILS',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 16),
              _buildDetailRow('Name', voter.name),
              pw.SizedBox(height: 12),
              _buildDetailRow('Voter ID', voter.voterId ?? 'N/A'),
              pw.SizedBox(height: 12),
              _buildDetailRow('House Number', voter.houseNumber ?? 'N/A'),
              pw.SizedBox(height: 12),
              _buildDetailRow('Guardian Name', voter.guardianName ?? 'N/A'),
            ],
          );
        },
      ),
    );

    final output = await getApplicationDocumentsDirectory();
    final file = File(
      '${output.path}/voter_verification_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());

    return file;
  }
}