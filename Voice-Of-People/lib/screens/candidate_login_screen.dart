import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/civic_auth_service.dart';
import '../services/email_otp_service.dart';
import 'new_candidate_dashboard.dart';

class CandidateLoginScreen extends StatefulWidget {
  const CandidateLoginScreen({super.key});

  @override
  State<CandidateLoginScreen> createState() => _CandidateLoginScreenState();
}

class _CandidateLoginScreenState extends State<CandidateLoginScreen> {
  final _emailController = TextEditingController();
  final _otpController = TextEditingController();

  bool _otpSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _sendOTP() async {
    final email = _emailController.text.trim();

    if (email.isEmpty) {
      _showError('Please enter your email');
      return;
    }

    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(email)) {
      _showError('Please enter a valid email');
      return;
    }

    setState(() => _isLoading = true);

    final result = await EmailOTPService.sendEmailOTP(email: email);

    setState(() => _isLoading = false);

    if (result['success']) {
      setState(() => _otpSent = true);
      _showSuccess('OTP sent to $email');
    } else {
      _showError(result['message'] ?? 'Failed to send OTP');
    }
  }

  Future<void> _verifyAndLogin() async {
    final otp = _otpController.text.trim();

    if (otp.isEmpty || otp.length != 6) {
      _showError('Please enter a valid 6-digit OTP');
      return;
    }

    setState(() => _isLoading = true);

    final email = _emailController.text.trim();

    // Verify OTP
    final verifyResult = await EmailOTPService.verifyOTP(
      identifier: email,
      otp: otp,
    );

    if (!verifyResult['success']) {
      setState(() => _isLoading = false);
      _showError(verifyResult['message'] ?? 'Invalid OTP');
      return;
    }

    if (!mounted) return;

    // Login candidate
    final authService = Provider.of<CivicAuthService>(context, listen: false);
    final success = await authService.loginCandidateWithEmail(email);

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const NewCandidateDashboard(),
          ),
          (route) => false,
        );
      }
    } else {
      _showError(authService.error ?? 'Login failed');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Candidate Login'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Icon(
              Icons.login,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Welcome Back',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _otpSent
                  ? 'Enter the OTP sent to your email'
                  : 'Enter your email to receive OTP',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // Email Field
            TextField(
              controller: _emailController,
              enabled: !_otpSent,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email Address',
                prefixIcon: Icon(Icons.email),
                hintText: 'Enter your registered email',
              ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 16),
              // OTP Field
              TextField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Enter OTP',
                  prefixIcon: Icon(Icons.lock_outline),
                  hintText: '6-digit OTP',
                  counterText: '',
                ),
              ),
            ],
            const SizedBox(height: 32),
            // Action Button
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : _otpSent
                      ? _verifyAndLogin
                      : _sendOTP,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      _otpSent ? 'Verify & Login' : 'Send OTP',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
            if (_otpSent) ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        setState(() {
                          _otpSent = false;
                          _otpController.clear();
                        });
                      },
                child: const Text('Change Email'),
              ),
              TextButton(
                onPressed: _isLoading ? null : _sendOTP,
                child: const Text('Resend OTP'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
