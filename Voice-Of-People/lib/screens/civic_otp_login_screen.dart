import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/civic_auth_service.dart';
import 'new_candidate_dashboard.dart';
import 'new_volunteer_dashboard.dart';

class CivicOTPLoginScreen extends StatefulWidget {
  final UserRole role;

  const CivicOTPLoginScreen({super.key, required this.role});

  @override
  State<CivicOTPLoginScreen> createState() => _CivicOTPLoginScreenState();
}

class _CivicOTPLoginScreenState extends State<CivicOTPLoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  bool _otpSent = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _sendOTP() async {
    final phone = _phoneController.text.trim();

    if (phone.isEmpty || phone.length < 10) {
      _showError('Please enter a valid phone number');
      return;
    }

    setState(() => _isLoading = true);

    final authService = Provider.of<CivicAuthService>(context, listen: false);
    final success = await authService.sendOTP(phone);

    setState(() => _isLoading = false);

    if (success) {
      setState(() => _otpSent = true);
      _showSuccess('OTP sent successfully');
    } else {
      _showError(authService.error ?? 'Failed to send OTP');
    }
  }

  Future<void> _verifyOTP() async {
    final otp = _otpController.text.trim();

    if (otp.isEmpty || otp.length != 6) {
      _showError('Please enter a valid 6-digit OTP');
      return;
    }

    // For candidates, name is required
    if (widget.role == UserRole.candidate) {
      final name = _nameController.text.trim();
      if (name.isEmpty) {
        _showError('Please enter your name');
        return;
      }
    }

    setState(() => _isLoading = true);

    final authService = Provider.of<CivicAuthService>(context, listen: false);
    final success = await authService.verifyOTPAndLogin(
      otp: otp,
      role: widget.role,
      name: widget.role == UserRole.candidate ? _nameController.text.trim() : null,
    );

    setState(() => _isLoading = false);

    if (success) {
      if (mounted) {
        // Navigate to appropriate dashboard
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => widget.role == UserRole.candidate
                ? const NewCandidateDashboard()
                : const NewVolunteerDashboard(),
          ),
        );
      }
    } else {
      _showError(authService.error ?? 'OTP verification failed');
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
    final roleName = widget.role == UserRole.candidate ? 'Candidate' : 'Volunteer';

    return Scaffold(
      appBar: AppBar(
        title: Text('$roleName Login'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 20),
            Icon(
              widget.role == UserRole.candidate
                  ? Icons.person_outline
                  : Icons.verified_user_outlined,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 24),
            Text(
              'Login as $roleName',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _otpSent
                  ? 'Enter the OTP sent to your phone'
                  : 'Enter your mobile number to receive OTP',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            // Phone Number Field
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              enabled: !_otpSent,
              maxLength: 10,
              decoration: InputDecoration(
                labelText: 'Mobile Number',
                prefixIcon: const Icon(Icons.phone),
                hintText: '10-digit mobile number',
                counterText: '',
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
                  labelText: 'OTP',
                  prefixIcon: Icon(Icons.lock_outline),
                  hintText: '6-digit OTP',
                  counterText: '',
                ),
              ),
              // Name field for candidates only
              if (widget.role == UserRole.candidate) ...[
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  keyboardType: TextInputType.name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Your Name',
                    prefixIcon: Icon(Icons.person),
                    hintText: 'Enter your full name',
                  ),
                ),
              ],
            ],
            const SizedBox(height: 32),
            // Action Button
            ElevatedButton(
              onPressed: _isLoading
                  ? null
                  : _otpSent
                      ? _verifyOTP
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
                      _otpSent ? 'Verify OTP' : 'Send OTP',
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
                          _nameController.clear();
                        });
                      },
                child: const Text('Change Phone Number'),
              ),
              TextButton(
                onPressed: _isLoading ? null : _sendOTP,
                child: const Text('Resend OTP'),
              ),
            ],
            const SizedBox(height: 24),
            // Info for volunteers
            if (widget.role == UserRole.volunteer)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Volunteers must be registered by admin before login.',
                        style: TextStyle(
                          color: Colors.blue.shade900,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
