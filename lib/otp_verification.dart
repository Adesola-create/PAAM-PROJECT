import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'constants.dart';

class OtpVerificationScreen extends StatefulWidget {
  const OtpVerificationScreen({super.key});

  @override
  _OtpVerificationScreenState createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final TextEditingController _otpController = TextEditingController();
  bool _isLoading = false;
  String? _email;
  String? _phone;
  bool _useEmail = true;
  bool _isPasswordReset = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    if (args != null) {
      _email = args['email'] as String?;
      _phone = args['phone'] as String?;
      _useEmail = args['useEmail'] ?? true;
      _isPasswordReset = args['isPasswordReset'] ?? false;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _verifyOtp() async {
    final otp = _otpController.text.trim();
    if (otp.isEmpty) {
      _showMessage('Please enter the OTP');
      return;
    }
    setState(() => _isLoading = true);
    try {
      // Simulate OTP verification
      await Future.delayed(const Duration(seconds: 2));
      if (_isPasswordReset) {
        Navigator.pushNamed(context, '/create-password', 
            arguments: _useEmail ? _email : _phone);
      } else {
        Navigator.pushNamed(context, '/profile-setup');
      }
    } catch (e) {
      _showMessage('Error verifying OTP.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: primaryColor,
        title: const Text('OTP Verification', 
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 60),
            const Text(
              'Verify OTP',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.black),
            ),
            const SizedBox(height: 10),
            Text(
              _useEmail ? 'Enter the OTP sent to your email.' : 'Enter the OTP sent to your phone.',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _otpController,
              decoration: const InputDecoration(
                labelText: 'OTP',
                hintText: 'Enter OTP',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: primaryButtonStyle.copyWith(
                      minimumSize: const WidgetStatePropertyAll(Size(double.infinity, 55)),
                    ),
                onPressed: _isLoading ? null : _verifyOtp,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Verify OTP'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}