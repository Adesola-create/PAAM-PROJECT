import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:url_launcher/url_launcher.dart';
import 'constants.dart';

class PDFReaderScreen extends StatefulWidget {
  final Map<String, dynamic> book;

  const PDFReaderScreen({super.key, required this.book});

  @override
  State<PDFReaderScreen> createState() => _PDFReaderScreenState();
}

class _PDFReaderScreenState extends State<PDFReaderScreen> {
  String? localPath;
  bool isLoading = true;
  String? error;
  int currentPage = 0;
  int totalPages = 0;
  PDFViewController? pdfController;

  @override
  void initState() {
    super.initState();
    _loadPDF();
  }

  Future<void> _loadPDF() async {
    try {
      final pdfUrl = widget.book['pdf_url'] ?? widget.book['file_url'];
      if (pdfUrl != null && pdfUrl.isNotEmpty) {
        // Download PDF and display inside the app
        await _downloadAndSavePDF(pdfUrl);
      } else {
        setState(() {
          error = 'PDF URL not available';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Failed to load PDF: $e';
        isLoading = false;
      });
    }
  }

  Future<void> _downloadAndSavePDF(String url) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fileName = '${widget.book['id'] ?? 'book'}.pdf';
      final file = File('${dir.path}/$fileName');

      if (await file.exists()) {
        setState(() {
          localPath = file.path;
          isLoading = false;
        });
        return;
      }

      final dio = Dio();
      dio.options.connectTimeout = Duration(seconds: 30);
      dio.options.receiveTimeout = Duration(seconds: 30);
      dio.options.headers = {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
      };

      await dio.download(url, file.path);

      setState(() {
        localPath = file.path;
        isLoading = false;
      });
    } catch (e) {
      // Try to open URL in browser as fallback
      setState(() {
        error = 'Cannot download PDF. Opening in browser instead.';
        isLoading = false;
      });
      _openInBrowser(url);
    }
  }

  Future<void> _openInBrowser(String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        Navigator.pop(context); // Close the PDF reader screen
      } else {
        setState(() {
          error = 'Cannot open PDF file. URL may be invalid.';
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error opening PDF: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book['title'] ?? 'PDF Reader'),
        actions: [
          if (totalPages > 0)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: Text(
                  '${currentPage + 1}/$totalPages',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
        ],
      ),
      body: isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: primaryColor),
                  const SizedBox(height: 16),
                  const Text('Opening PDF...'),
                ],
              ),
            )
          : error != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Error',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error!,
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        isLoading = true;
                        error = null;
                      });
                      _loadPDF();
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            )
          : localPath != null
          ? PDFView(
              filePath: localPath,
              enableSwipe: true,
              swipeHorizontal: false,
              autoSpacing: true,
              pageFling: true,
              onRender: (pages) {
                setState(() {
                  totalPages = pages ?? 0;
                });
              },
              onViewCreated: (controller) {
                pdfController = controller;
              },
              onPageChanged: (page, total) {
                setState(() {
                  currentPage = page ?? 0;
                });
              },
            )
          : Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.picture_as_pdf, size: 80, color: primaryColor),
                  const SizedBox(height: 16),
                  Text(
                    'Unable to display PDF',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[700],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'The PDF could not be loaded.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
    );
  }
}
