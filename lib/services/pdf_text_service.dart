import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:path_provider/path_provider.dart';

class PdfOcrService {
  /// Extract text from PDF in assets using OCR
  static Future<String> extractTextFromAssets() async {
    try {
      print('Starting PDF OCR extraction...');
      
      // Load PDF from assets
      final ByteData data = await rootBundle.load('assets/files/EcList.pdf');
      final Uint8List pdfBytes = data.buffer.asUint8List();
      
      print('PDF loaded. Size: ${pdfBytes.length} bytes');
      
      // Convert PDF pages to images
      final images = await _convertPdfToImages(pdfBytes);
      print('Converted PDF to ${images.length} images');
      
      if (images.isEmpty) {
        throw Exception('No images generated from PDF');
      }
      
      // Perform OCR on each image
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final StringBuffer fullText = StringBuffer();
      
      for (int i = 0; i < images.length; i++) {
        print('Processing page ${i + 1}/${images.length}...');
        
        // Save image temporarily
        final tempDir = await getTemporaryDirectory();
        final imagePath = '${tempDir.path}/pdf_page_$i.png';
        final imageFile = File(imagePath);
        await imageFile.writeAsBytes(images[i]);
        
        // Perform OCR
        final inputImage = InputImage.fromFilePath(imagePath);
        final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
        
        // Extract text
        final pageText = recognizedText.text;
        print('Page ${i + 1} text length: ${pageText.length}');
        
        fullText.writeln(pageText);
        fullText.writeln('---PAGE_BREAK---');
        
        // Clean up temp file
        try {
          await imageFile.delete();
        } catch (e) {
          print('Failed to delete temp file: $e');
        }
      }
      
      await textRecognizer.close();
      
      final extractedText = fullText.toString();
      print('PDF extraction complete. Total text length: ${extractedText.length}');
      
      if (extractedText.length < 100) {
        print('WARNING: Extracted text is suspiciously short!');
        print('Extracted text: $extractedText');
      }
      
      return extractedText;
    } catch (e) {
      print('Error in PDF OCR extraction: $e');
      rethrow;
    }
  }
  
  /// Convert PDF bytes to list of PNG images
  static Future<List<Uint8List>> _convertPdfToImages(Uint8List pdfBytes) async {
    try {
      // Use printing package to render PDF pages as images
      final images = <Uint8List>[];
      
      // Render each page at high resolution (300 DPI for better OCR)
      await for (var page in Printing.raster(
        pdfBytes,
        pages: null, // Process all pages
        dpi: 300, // Higher DPI = better OCR accuracy
      )) {
        final image = await page.toPng();
        images.add(image);
      }
      
      return images;
    } catch (e) {
      print('Error converting PDF to images: $e');
      
      // Fallback: try with lower DPI
      try {
        print('Retrying with 150 DPI...');
        final images = <Uint8List>[];
        
        await for (var page in Printing.raster(
          pdfBytes,
          dpi: 150,
        )) {
          final image = await page.toPng();
          images.add(image);
        }
        
        return images;
      } catch (e2) {
        print('Fallback also failed: $e2');
        rethrow;
      }
    }
  }
}

// Required dependencies in pubspec.yaml:
/*
dependencies:
  printing: ^5.11.0
  google_mlkit_text_recognition: ^0.10.0
  path_provider: ^2.1.0
  
  # pdf package is NOT needed for text extraction, only if creating PDFs
*/