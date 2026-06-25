import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../services/auth_service.dart';
import '../models/user_model.dart';
import 'auth_home_screen.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _locationController = TextEditingController();
  String _phoneNumber = '';
  bool _isLoadingLocation = false;
  bool _locationFetchFailed = false;
  String? _fetchedLocation;
  Position? _currentPosition;

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  static const String VOLUNTEER_EMAIL = 'docifydr@gmail.com';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(parent: _animationController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic));
    _animationController.forward();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<bool> _handleLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (!mounted) return false;
      _showLocationServiceDialog();
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) return false;
        _showSnackBar('Location permission denied', isError: true);
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (!mounted) return false;
      _showPermissionDeniedDialog();
      return false;
    }
    return true;
  }

  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [const Color(0xFFF9A825), const Color(0xFFFFD54F)]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.location_off_rounded, color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 16),
                  const Text('Enable Location', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text('Location services are disabled. Please enable them to auto-detect your location.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.5)),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () { Navigator.pop(ctx); Geolocator.openLocationSettings(); },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF9A825)),
                          child: const Text('Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        contentPadding: EdgeInsets.zero,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [const Color(0xFFE53935), const Color(0xFFEF5350)]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                    child: const Icon(Icons.warning_rounded, color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 16),
                  const Text('Permission Required', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Text('Location permissions are permanently denied. Please enable them in app settings.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey.shade700, height: 1.5)),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(child: TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Cancel', style: TextStyle(color: Colors.grey.shade600)))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () { Navigator.pop(ctx); Geolocator.openAppSettings(); },
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB71C1C)),
                          child: const Text('App Settings', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _getCurrentLocation() async {
    if (_isLoadingLocation) return;
    setState(() { _isLoadingLocation = true; _locationController.text = ''; _fetchedLocation = null; _locationFetchFailed = false; });

    try {
      final hasPermission = await _handleLocationPermission();
      if (!hasPermission) { setState(() { _isLoadingLocation = false; _locationFetchFailed = true; }); return; }

      _currentPosition = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.best, timeLimit: const Duration(seconds: 15));
      List<Placemark> placemarks = await placemarkFromCoordinates(_currentPosition!.latitude, _currentPosition!.longitude);

      String address = '';
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        List<String> parts = [];
        if (place.street?.isNotEmpty ?? false) parts.add(place.street!);
        if (place.subLocality?.isNotEmpty ?? false) parts.add(place.subLocality!);
        if (place.locality?.isNotEmpty ?? false) parts.add(place.locality!);
        if (place.administrativeArea?.isNotEmpty ?? false) parts.add(place.administrativeArea!);
        if (place.postalCode?.isNotEmpty ?? false) parts.add(place.postalCode!);
        address = parts.join(', ');
      }
      if (address.isEmpty) address = '${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}';

      setState(() { _fetchedLocation = address; _locationController.text = _fetchedLocation!; _isLoadingLocation = false; _locationFetchFailed = false; });
      if (!mounted) return;
      _showSnackBar('Location detected successfully', isError: false);
    } catch (e) {
      setState(() { _isLoadingLocation = false; _locationFetchFailed = true; });
      if (!mounted) return;
      _showSnackBar('Failed to get location. Please try again.', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white), const SizedBox(width: 12), Expanded(child: Text(message))]),
        backgroundColor: isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;
    final authService = Provider.of<AuthService>(context, listen: false);
    final email = _emailController.text.trim().toLowerCase();
    final isVolunteer = email == VOLUNTEER_EMAIL.toLowerCase();

    final user = UserModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      email: email,
      phone: _phoneNumber,
      location: _locationController.text.trim(),
      isVolunteer: isVolunteer,
    );

    final success = await authService.registerUser(user);
    if (success && mounted) {
      _showSnackBar(isVolunteer ? 'Volunteer account created!' : 'Registration successful!', isError: false);
      Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_) => const AuthHomeScreen()), (route) => false);
    } else if (mounted) {
      _showSnackBar(authService.error ?? 'Registration failed', isError: true);
    }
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
              colors: [const Color(0xFFB71C1C).withOpacity(0.85), const Color(0xFFD32F2F).withOpacity(0.8), const Color(0xFFF9A825).withOpacity(0.8), const Color(0xFFFFD54F).withOpacity(0.85)],
              stops: const [0.0, 0.3, 0.7, 1.0],
            ),
          ),
          child: SafeArea(
            child: Consumer<AuthService>(
              builder: (context, authService, child) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: FadeTransition(
                      opacity: _fadeAnimation,
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildBackButton(),
                            const SizedBox(height: 20),
                            _buildHeader(),
                            const SizedBox(height: 30),
                            _buildFormCard(authService),
                            const SizedBox(height: 24),
                            _buildLoginLink(),
                            const SizedBox(height: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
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
          decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(0.3))),
          child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 20, offset: const Offset(0, 10))]),
          child: Icon(Icons.person_add_rounded, size: 50, color: const Color(0xFFB71C1C)),
        ),
        const SizedBox(height: 24),
        const Text('Create Account', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: 0.5)),
        const SizedBox(height: 8),
        Text('Fill in your details to get started', style: TextStyle(fontSize: 16, color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildFormCard(AuthService authService) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 30, offset: const Offset(0, 15))]),
      child: Column(
        children: [
          _buildTextField(_nameController, 'Full Name', 'Enter your full name', Icons.person_outline_rounded, null, null, (v) => v?.isEmpty ?? true ? 'Please enter your name' : null),
          const SizedBox(height: 20),
          _buildTextField(_emailController, 'Email Address', 'Enter your email', Icons.email_outlined, TextInputType.emailAddress, 'Use docifydr@gmail.com for volunteer access', (v) { if (v?.isEmpty ?? true) return 'Please enter your email'; if (!v!.contains('@')) return 'Please enter a valid email'; return null; }),
          const SizedBox(height: 20),
          _buildPhoneField(),
          const SizedBox(height: 20),
          _buildLocationField(),
          const SizedBox(height: 28),
          _buildSignUpButton(authService),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, String hint, IconData icon, TextInputType? keyboardType, String? helperText, String? Function(String?)? validator) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        labelText: label, hintText: hint, helperText: helperText, helperStyle: TextStyle(fontSize: 11, color: Colors.grey.shade500),
        prefixIcon: Icon(icon, color: const Color(0xFFB71C1C)),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFB71C1C), width: 2)),
        filled: true, fillColor: Colors.grey.shade50, contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
      validator: validator,
    );
  }

  Widget _buildPhoneField() {
    return IntlPhoneField(
      decoration: InputDecoration(
        labelText: 'Phone Number',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFB71C1C), width: 2)),
        filled: true, fillColor: Colors.grey.shade50, contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      ),
      initialCountryCode: 'IN',
      onChanged: (phone) => _phoneNumber = phone.completeNumber,
      validator: (value) => (value == null || value.number.isEmpty) ? 'Please enter your phone number' : null,
    );
  }

  Widget _buildLocationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _locationController,
          enabled: false,
          maxLines: 2,
          style: TextStyle(fontSize: 14, color: _fetchedLocation != null ? const Color(0xFF1A1A1A) : Colors.grey.shade600),
          decoration: InputDecoration(
            labelText: 'Location',
            hintText: _isLoadingLocation ? 'Getting your location...' : _locationFetchFailed ? 'Location not detected' : 'Location will be auto-detected',
            prefixIcon: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: _isLoadingLocation
                  ? Padding(padding: const EdgeInsets.all(12), child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(const Color(0xFFB71C1C)))))
                  : Icon(_fetchedLocation != null ? Icons.my_location_rounded : Icons.location_off_rounded, color: _fetchedLocation != null ? const Color(0xFF43A047) : _locationFetchFailed ? Colors.orange : Colors.grey.shade400),
            ),
            suffixIcon: _fetchedLocation != null ? Padding(padding: const EdgeInsets.only(bottom: 20), child: Icon(Icons.check_circle_rounded, color: const Color(0xFF43A047))) : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.shade300)),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: _fetchedLocation != null ? const Color(0xFF43A047) : _locationFetchFailed ? Colors.orange : Colors.grey.shade300, width: _fetchedLocation != null || _locationFetchFailed ? 2 : 1)),
            filled: true, fillColor: _fetchedLocation != null ? const Color(0xFF43A047).withOpacity(0.05) : _locationFetchFailed ? Colors.orange.withOpacity(0.05) : Colors.grey.shade50,
            contentPadding: const EdgeInsets.all(16),
          ),
          validator: (v) => (v?.isEmpty ?? true) ? 'Location not found. Please enable GPS.' : null,
        ),
        if (_isLoadingLocation)
          Padding(
            padding: const EdgeInsets.only(top: 12, left: 4),
            child: Row(children: [
              SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(const Color(0xFFB71C1C)))),
              const SizedBox(width: 8),
              Text('Fetching your current location...', style: TextStyle(fontSize: 12, color: const Color(0xFFB71C1C), fontStyle: FontStyle.italic)),
            ]),
          ),
        if (_fetchedLocation != null)
          Padding(
            padding: const EdgeInsets.only(top: 12, left: 4),
            child: Row(children: [
              Icon(Icons.check_circle_rounded, size: 14, color: const Color(0xFF43A047)),
              const SizedBox(width: 6),
              Expanded(child: Text('Location detected via GPS', style: TextStyle(fontSize: 12, color: const Color(0xFF43A047), fontWeight: FontWeight.w600))),
              TextButton.icon(onPressed: _isLoadingLocation ? null : _getCurrentLocation, icon: const Icon(Icons.refresh_rounded, size: 16), label: const Text('Refresh'), style: TextButton.styleFrom(foregroundColor: const Color(0xFFB71C1C), padding: const EdgeInsets.symmetric(horizontal: 8))),
            ]),
          ),
        if (_locationFetchFailed && !_isLoadingLocation && _fetchedLocation == null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.orange.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.orange.withOpacity(0.3))),
                child: Row(children: [Icon(Icons.warning_rounded, color: Colors.orange, size: 20), const SizedBox(width: 8), Expanded(child: Text('Unable to detect location automatically', style: TextStyle(fontSize: 12, color: Colors.orange.shade800, fontWeight: FontWeight.w500)))]),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _getCurrentLocation,
                  icon: const Icon(Icons.gps_fixed_rounded, size: 20),
                  label: const Text('Get My Location', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB71C1C), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 2),
                ),
              ),
            ]),
          ),
      ],
    );
  }

  Widget _buildSignUpButton(AuthService authService) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: (authService.isLoading || _isLoadingLocation) ? [Colors.grey.shade400, Colors.grey.shade500] : [const Color(0xFFF9A825), const Color(0xFFFFD54F)]),
        borderRadius: BorderRadius.circular(16),
        boxShadow: (authService.isLoading || _isLoadingLocation) ? null : [BoxShadow(color: const Color(0xFFF9A825).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))],
      ),
      child: ElevatedButton(
        onPressed: (authService.isLoading || _isLoadingLocation) ? null : _handleSignUp,
        style: ElevatedButton.styleFrom(backgroundColor: Colors.transparent, shadowColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
        child: (authService.isLoading || _isLoadingLocation)
            ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: const [Icon(Icons.person_add_rounded, color: Color(0xFFB71C1C)), SizedBox(width: 12), Text('CREATE ACCOUNT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFB71C1C), letterSpacing: 1.5))]),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(16)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Already have an account? ', style: TextStyle(color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.w500)),
          GestureDetector(onTap: () => Navigator.pop(context), child: const Text('Login', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16, decoration: TextDecoration.underline, decorationColor: Colors.white))),
        ]),
      ),
    );
  }
}