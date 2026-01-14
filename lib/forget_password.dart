import 'package:flutter/material.dart';
import 'constants.dart';
import 'services/api_service.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});

  @override
  _ForgetPasswordScreenState createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _useEmail = true;
  bool _isLoading = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _sendOtp() async {
    setState(() => _isLoading = true);
    try {
      if (_useEmail) {
        final email = _emailController.text.trim();
        if (email.isEmpty) {
          _showMessage('Please enter your email');
          setState(() => _isLoading = false);
          return;
        }
        final response = await ApiService.resendOtp(email: email);
        if (response["status"] == "success") {
           _showMessage(response["message"]);
          Navigator.pushNamed(context, '/otp-verification', arguments: {"email": email, "useEmail": true, "isPasswordReset": true});
        } else {
          _showMessage(response["message"] ?? 'Failed to send OTP.');
        }
      } else {
        final phone = _phoneController.text.trim();
        if (phone.isEmpty) {
          _showMessage('Please enter your phone number');
          setState(() => _isLoading = false);
          return;
        }
        // Implement phone OTP API if available
        // For now, just show message
        _showMessage('OTP sent to your phone (mock).');
        Navigator.pushNamed(context, '/otp-verification', arguments: {"phone": phone, "useEmail": false, "isPasswordReset": true});
      }
    } catch (e) {
      _showMessage('Error sending OTP.');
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
        title: const Text('Forgot Password', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            const SizedBox(height: 60),
            const Text(
              'Reset your password',
              style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.black),
            ),
            const SizedBox(height: 10),
            const Text(
              'Enter your email to receive an OTP.',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 40),
            // Row(
            //   children: [
            //     Expanded(
            //       child: ElevatedButton(
            //         style: _useEmail ? primaryButtonStyle : secondaryButtonStyle,
            //         onPressed: () => setState(() => _useEmail = true),
            //         child: const Text('Email'),
            //       ),
            //     ),
            //     const SizedBox(width: 10),
            //     Expanded(
            //       child: ElevatedButton(
            //         style: !_useEmail ? primaryButtonStyle : secondaryButtonStyle,
            //         onPressed: () => setState(() => _useEmail = false),
            //         child: const Text('Phone'),
            //       ),
            //     ),
            //   ],
            // ),
            
          // const SizedBox(height: 30),
            _useEmail
                ? TextField(
                    controller: _emailController,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      hintText: 'Enter your email',
                      border: OutlineInputBorder(),
                    ),
                  )
                : TextField(
                    controller: _phoneController,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'Enter your phone number',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: primaryButtonStyle,
                onPressed: _isLoading ? null : _sendOtp,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Send OTP'),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}
