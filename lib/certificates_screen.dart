import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'pdf_viewer_screen.dart';
import 'dart:convert';
//import 'dart:io';
import 'package:http/http.dart' as http;
import 'constants.dart';

class CertificatesScreen extends StatefulWidget {
  const CertificatesScreen({super.key});

  @override
  State<CertificatesScreen> createState() => _CertificatesScreenState();
}

class _CertificatesScreenState extends State<CertificatesScreen> {
  List<Certificate> availableCertificates = [];
  bool isLoading = true;
  String? userId;

  @override
  void initState() {
    super.initState();
    _loadCertificates();
  }

  Future<void> _loadCertificates() async {
    final prefs = await SharedPreferences.getInstance();
    final userData = prefs.getString('userData') ?? '';
    
    if (userData.isEmpty) {
      setState(() {
        isLoading = false;
      });
      return;
    }

    final userMap = jsonDecode(userData);
    userId = userMap['id'].toString();
    
    // Load cached certificates first
    await _loadCachedCertificates();
    
    // Then check for updates in background
    _checkCertificates();
  }

  Future<void> _loadCachedCertificates() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString('certificates_$userId');
    
    if (cachedData != null && mounted) {
      final List<dynamic> certificateList = jsonDecode(cachedData);
      setState(() {
        availableCertificates = certificateList.map((cert) => Certificate(
          programId: cert['programId'],
          url: cert['url'],
          title: cert['title'],
        )).toList();
        isLoading = false;
      });
    }
  }

  Future<void> _checkCertificates() async {
    if (userId == null) return;

    List<Certificate> certificates = [];
    
    for (int programId = 1; programId <= 5; programId++) {
      final url = 'https://portal.paamintl.org/uploads/certificates/${userId}_$programId.pdf';
      
      try {
        final response = await http.head(Uri.parse(url)).timeout(Duration(seconds: 5));
        
        if (response.statusCode == 200) {
          certificates.add(Certificate(
            programId: programId,
            url: url,
            title: _getProgramTitle(programId),
          ));
        }
      } catch (e) {
        //print('Certificate not found for program $programId: $e');
      }
    }

    // Save to cache
    await _saveCertificates(certificates);
    
    if (mounted) {
      setState(() {
        availableCertificates = certificates;
        isLoading = false;
      });
    }
  }

  Future<void> _saveCertificates(List<Certificate> certificates) async {
    final prefs = await SharedPreferences.getInstance();
    final certificateData = certificates.map((cert) => {
      'programId': cert.programId,
      'url': cert.url,
      'title': cert.title,
    }).toList();
    
    await prefs.setString('certificates_$userId', jsonEncode(certificateData));
  }

  String _getProgramTitle(int programId) {
    switch (programId) {
      case 1: return 'Leadership Training program';
      case 2: return 'Global Mandate Training Program';
      case 3: return 'Member Orientation Program';
      default: return 'Program $programId';
    }
  }

  void _openCertificate(String url, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PDFViewerScreen(
          url: url,
          title: title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'My Certificates',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Certificates',
              style: GoogleFonts.poppins(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your earned certificates from completed programs',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _buildCertificatesList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCertificatesList() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (availableCertificates.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.workspace_premium, size: 80, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No certificates available',
              style: GoogleFonts.poppins(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete programs to earn certificates',
              style: GoogleFonts.poppins(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: availableCertificates.length,
      itemBuilder: (context, index) {
        final certificate = availableCertificates[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: primaryColor.withOpacity(0.1),
              child: Icon(Icons.workspace_premium, color: primaryColor),
            ),
            title: Text(
              certificate.title,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              'Certificate of Completion',
              style: GoogleFonts.poppins(color: Colors.grey[600]),
            ),
            trailing: Icon(Icons.download, color: primaryColor),
            onTap: () => _openCertificate(certificate.url, certificate.title),
          ),
        );
      },
    );
  }
}

class Certificate {
  final int programId;
  final String url;
  final String title;

  Certificate({
    required this.programId,
    required this.url,
    required this.title,
  });
}