import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'constants.dart';

class CreatePasswordScreen extends StatefulWidget {
  const CreatePasswordScreen({super.key});

  @override
  _CreatePasswordScreenState createState() => _CreatePasswordScreenState();
}

class _CreatePasswordScreenState extends State<CreatePasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _isLoading = false;

  String? _email;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _email = ModalRoute.of(context)?.settings.arguments as String?;
  }

  Future<void> _resetPassword() async {
    final password = _passwordController.text.trim();
    final confirm = _confirmController.text.trim();
    if (password.isEmpty || confirm.isEmpty) {
      _showMessage('Please fill all fields');
      return;
    }
    if (password != confirm) {
      _showMessage('Passwords do not match');
      return;
    }
    if (_email == null) {
      _showMessage('Missing email context');
      return;
    }
    setState(() => _isLoading = true);
    try {
      // Call API to reset password and print server response
      final response = await ApiService.resetPassword(
        identifier: _email!,
        newPassword: password,
        newPassword2: password,
      );

      // Print full response for debugging
      // ignore: avoid_print
      //print('ResetPassword response: $response');

      final msg = response['message'] ?? response['data'] ?? 'Password updated';

      if (response['status'] == 'success') {
        _showMessage(msg.toString());
        Navigator.pushReplacementNamed(context, '/login');
      } else {
        _showMessage(msg.toString());
      }
    } catch (e) {
      _showMessage('Error resetting password.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Password')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 30),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'New Password',
                hintText: 'Enter new password',
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirm Password',
                hintText: 'Re-enter new password',
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _resetPassword,
                style: primaryButtonStyle.copyWith(
                  minimumSize: const WidgetStatePropertyAll(
                    Size(double.infinity, 55),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Create Password'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
