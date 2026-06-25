import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import 'dart:math' as math;
import '../services/auth_service.dart';
import '../services/otp_service.dart';
import 'candidate_dashboard.dart';
import 'volunteer_dashboard.dart';

class OTPVerificationScreen extends StatefulWidget {
  final String identifier;
  final bool isEmail;
  final bool isVolunteer;

  const OTPVerificationScreen({
    super.key,
    required this.identifier,
    required this.isEmail,
    required this.isVolunteer,
  });

  @override
  State<OTPVerificationScreen> createState() => _OTPVerificationScreenState();
}

class _OTPVerificationScreenState extends State<OTPVerificationScreen>
    with TickerProviderStateMixin {
  final List<TextEditingController> _otpControllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  bool _isLoading = false;
  int _resendTimer = 60;
  Timer? _timer;
  bool _canResend = false;

  late AnimationController _fadeController;
  late AnimationController _pulseController;
  late AnimationController _timerAnimController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _startResendTimer();
    _focusNodes[0].requestFocus();
  }

  void _initAnimations() {
    _fadeController = AnimationController(duration: const Duration(milliseconds: 800), vsync: this);
    _pulseController = AnimationController(duration: const Duration(milliseconds: 1500), vsync: this);
    _timerAnimController = AnimationController(duration: const Duration(seconds: 60), vsync: this);

    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOutCubic),
    );

    _fadeController.forward();
    _pulseController.repeat(reverse: true);
    _timerAnimController.forward();
  }

  @override
  void dispose() {
    for (var c in _otpControllers) c.dispose();
    for (var n in _focusNodes) n.dispose();
    _timer?.cancel();
    _fadeController.dispose();
    _pulseController.dispose();
    _timerAnimController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _canResend = false;
    _resendTimer = 60;
    _timerAnimController.reset();
    _timerAnimController.forward();

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendTimer > 0) {
        setState(() => _resendTimer--);
      } else {
        setState(() => _canResend = true);
        timer.cancel();
      }
    });
  }

  String _getOTP() => _otpControllers.map((c) => c.text).join();

  Future<void> _verifyOTP() async {
    final otp = _getOTP();
    if (otp.length != 6) {
      _showSnackBar('Please enter complete OTP', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final result = await OTPService.verifyOTP(widget.identifier, otp);

    if (result['success'] == true) {
      final authService = Provider.of<AuthService>(context, listen: false);
      final loginSuccess = await authService.loginUser(widget.identifier, widget.isEmail, widget.isVolunteer);

      setState(() => _isLoading = false);

      if (loginSuccess && mounted) {
        _showSnackBar('Login successful!', isError: false);
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => widget.isVolunteer ? const VolunteerDashboard() : const CandidateDashboard()),
          (route) => false,
        );
      } else if (mounted) {
        _showSnackBar(authService.error ?? 'Login failed', isError: true);
      }
    } else {
      setState(() => _isLoading = false);
      if (mounted) {
        _showSnackBar(result['message'] ?? 'Invalid OTP', isError: true);
        for (var c in _otpControllers) c.clear();
        _focusNodes[0].requestFocus();
      }
    }
  }

  Future<void> _resendOTP() async {
    setState(() => _isLoading = true);

    Map<String, dynamic> result;
    if (widget.isEmail) {
      result = await OTPService.sendEmailOTP(widget.identifier, widget.isVolunteer ? 'Volunteer' : 'User');
    } else {
      result = await OTPService.sendSMSOTP(widget.identifier, widget.isVolunteer ? 'Volunteer' : 'User');
    }

    setState(() => _isLoading = false);

    if (result['success'] == true && mounted) {
      _showSnackBar('OTP resent successfully!', isError: false);
      for (var c in _otpControllers) c.clear();
      _focusNodes[0].requestFocus();
      _startResendTimer();
    } else if (mounted) {
      _showSnackBar(result['message'] ?? 'Failed to resend OTP', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white),
          const SizedBox(width: 12),
          Expanded(child: Text(message)),
        ]),
        backgroundColor: isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/background.png'),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(Colors.black.withOpacity(0.3), BlendMode.darken),
          ),
        ),
        child: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFFB71C1C).withOpacity(0.85),
                const Color(0xFFD32F2F).withOpacity(0.8),
                const Color(0xFFF9A825).withOpacity(0.8),
                const Color(0xFFFFD54F).withOpacity(0.85),
              ],
              stops: const [0.0, 0.3, 0.7, 1.0],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: SlideTransition(
                position: _slideAnimation,
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBackButton(),
                      const SizedBox(height: 20),
                      _buildHeader(),
                      const SizedBox(height: 40),
                      _buildOTPCard(),
                      const SizedBox(height: 24),
                      _buildSecurityNote(),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBackButton() {
    return Align(
      alignment: Alignment.centerLeft,
      child: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        ScaleTransition(
          scale: _pulseAnimation,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 25, offset: const Offset(0, 10))],
            ),
            child: Icon(Icons.verified_user_rounded, size: 55, color: const Color(0xFFB71C1C)),
          ),
        ),
        const SizedBox(height: 28),
        const Text('Verification Code', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5)),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
          child: Column(
            children: [
              Text('We sent a verification code to', style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.9))),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(widget.isEmail ? Icons.email_rounded : Icons.phone_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(widget.identifier, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOTPCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 30, offset: const Offset(0, 15))],
      ),
      child: Column(
        children: [
          _buildOTPFields(),
          const SizedBox(height: 28),
          _buildCircularTimer(),
          const SizedBox(height: 28),
          _buildVerifyButton(),
          const SizedBox(height: 20),
          _buildResendSection(),
        ],
      ),
    );
  }

Widget _buildOTPFields() {
  return LayoutBuilder(
    builder: (context, constraints) {
      // Calculate the available width and size each box accordingly
      final availableWidth = constraints.maxWidth;
      final spacing = 8.0; // Space between boxes
      final totalSpacing = spacing * 5; // 5 gaps between 6 boxes
      final boxWidth = (availableWidth - totalSpacing) / 6;
      
      return Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween, // Changed from spaceEvenly
        children: List.generate(6, (index) {
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: Duration(milliseconds: 300 + (index * 100)),
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Container(
                  width: boxWidth.clamp(40.0, 48.0), // Minimum 40px, maximum 48px
                  height: 58,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: _focusNodes[index].hasFocus 
                          ? const Color(0xFFB71C1C) 
                          : _otpControllers[index].text.isNotEmpty 
                              ? const Color(0xFF43A047) 
                              : Colors.grey.shade300,
                      width: _focusNodes[index].hasFocus ? 2.5 : 1.5,
                    ),
                    boxShadow: _focusNodes[index].hasFocus
                        ? [BoxShadow(
                            color: const Color(0xFFB71C1C).withOpacity(0.2), 
                            blurRadius: 10, 
                            offset: const Offset(0, 4)
                          )]
                        : null,
                  ),
                  child: TextField(
                    controller: _otpControllers[index],
                    focusNode: _focusNodes[index],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    maxLength: 1,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    style: TextStyle(
                      fontSize: 24, 
                      fontWeight: FontWeight.bold, 
                      color: const Color(0xFFB71C1C)
                    ),
                    decoration: const InputDecoration(
                      counterText: '', 
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                    ),
                    onChanged: (value) {
                      setState(() {});
                      if (value.isNotEmpty && index < 5) {
                        _focusNodes[index + 1].requestFocus();
                      } else if (value.isEmpty && index > 0) {
                        _focusNodes[index - 1].requestFocus();
                      }
                      if (index == 5 && value.isNotEmpty) _verifyOTP();
                    },
                  ),
                ),
              );
            },
          );
        }),
      );
    },
  );
}
  Widget _buildCircularTimer() {
    return AnimatedBuilder(
      animation: _timerAnimController,
      builder: (context, child) {
        return Column(
          children: [
            SizedBox(
              width: 80,
              height: 80,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: 1 - _timerAnimController.value,
                    strokeWidth: 6,
                    backgroundColor: Colors.grey.shade200,
                    valueColor: AlwaysStoppedAnimation(
                      _resendTimer > 30 ? const Color(0xFF43A047) : _resendTimer > 10 ? const Color(0xFFF9A825) : const Color(0xFFE53935),
                    ),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_canResend ? Icons.refresh_rounded : Icons.timer_rounded, size: 20, color: _canResend ? const Color(0xFF43A047) : Colors.grey.shade600),
                        const SizedBox(height: 2),
                        Text(
                          _canResend ? 'Ready' : '${_resendTimer}s',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: _canResend ? const Color(0xFF43A047) : Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(_canResend ? 'You can resend now' : 'Code expires in ${_resendTimer}s', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
        );
      },
    );
  }

  Widget _buildVerifyButton() {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: _isLoading ? [Colors.grey.shade400, Colors.grey.shade500] : [const Color(0xFFB71C1C), const Color(0xFFD32F2F)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: _isLoading ? null : [BoxShadow(color: const Color(0xFFB71C1C).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : _verifyOTP,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        child: _isLoading
            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                Icon(Icons.verified_rounded, color: Colors.white),
                SizedBox(width: 12),
                Text('VERIFY CODE', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 1.5)),
              ]),
      ),
    );
  }

  Widget _buildResendSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text("Didn't receive code? ", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.w500)),
        GestureDetector(
          onTap: _canResend && !_isLoading ? _resendOTP : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _canResend ? const Color(0xFFB71C1C).withOpacity(0.1) : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Resend OTP',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: _canResend ? const Color(0xFFB71C1C) : Colors.grey.shade400),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityNote() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withOpacity(0.3))),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), shape: BoxShape.circle),
            child: const Icon(Icons.shield_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Secure Verification', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                Text('Your data is encrypted and protected', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}