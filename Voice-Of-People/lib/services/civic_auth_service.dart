import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import '../models/candidate_model.dart';
import '../models/volunteer_model.dart';
import 'firestore_service.dart';

enum UserRole { candidate, volunteer }

class CivicAuthService extends ChangeNotifier {
  final firebase_auth.FirebaseAuth _auth = firebase_auth.FirebaseAuth.instance;

  CandidateModel? _currentCandidate;
  VolunteerModel? _currentVolunteer;
  UserRole? _currentRole;
  bool _isLoading = false;
  String? _error;
  String? _verificationId;

  CandidateModel? get currentCandidate => _currentCandidate;
  VolunteerModel? get currentVolunteer => _currentVolunteer;
  UserRole? get currentRole => _currentRole;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentCandidate != null || _currentVolunteer != null;
  String? get currentUserId => _currentCandidate?.id ?? _currentVolunteer?.id;
  String? get currentUserName => _currentCandidate?.name ?? _currentVolunteer?.name;
  String? get currentUserPhone => _currentCandidate?.phone ?? _currentVolunteer?.phone;

  /// Send OTP to phone number
  Future<bool> sendOTP(String phoneNumber) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Ensure phone number has country code
      String formattedPhone = phoneNumber.trim();
      if (!formattedPhone.startsWith('+')) {
        formattedPhone = '+91$formattedPhone'; // Default to India
      }

      await _auth.verifyPhoneNumber(
        phoneNumber: formattedPhone,
        timeout: const Duration(seconds: 60),
        verificationCompleted: (firebase_auth.PhoneAuthCredential credential) async {
          // Auto-verification (Android only)
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (firebase_auth.FirebaseAuthException e) {
          _error = e.message ?? 'Verification failed';
          _isLoading = false;
          notifyListeners();
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          _isLoading = false;
          notifyListeners();
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );

      return true;
    } catch (e) {
      _error = 'Failed to send OTP: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Verify OTP and login as selected role
  Future<bool> verifyOTPAndLogin({
    required String otp,
    required UserRole role,
    String? name, // Required for new candidates
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      if (_verificationId == null) {
        _error = 'Verification ID not found. Please resend OTP.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Create credential
      final credential = firebase_auth.PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: otp,
      );

      // Sign in with credential
      final userCredential = await _auth.signInWithCredential(credential);
      final phoneNumber = userCredential.user?.phoneNumber;

      if (phoneNumber == null) {
        _error = 'Phone number not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      if (role == UserRole.volunteer) {
        // Volunteer must exist in system
        final volunteer = await FirestoreService.getVolunteerByPhone(phoneNumber);

        if (volunteer == null) {
          _error = 'Volunteer not found. Please contact admin to register.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        if (!volunteer.isActive) {
          _error = 'Your volunteer account is deactivated. Please contact admin.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        _currentVolunteer = volunteer;
        _currentRole = UserRole.volunteer;
        await _saveUserLocally(volunteer.id, volunteer.name, phoneNumber, role);
      } else {
        // Candidate - create if doesn't exist
        CandidateModel? candidate = await FirestoreService.getCandidateByPhone(phoneNumber);

        if (candidate == null) {
          // Create new candidate
          if (name == null || name.isEmpty) {
            _error = 'Name is required for new candidates';
            _isLoading = false;
            notifyListeners();
            return false;
          }

          final now = DateTime.now();
          candidate = CandidateModel(
            id: userCredential.user!.uid,
            name: name,
            email: '', // No email for phone-based registration
            phone: phoneNumber,
            createdAt: now,
            updatedAt: now,
          );

          await FirestoreService.saveCandidate(candidate);
        }

        _currentCandidate = candidate;
        _currentRole = UserRole.candidate;
        await _saveUserLocally(candidate.id, candidate.name, phoneNumber, role);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'OTP verification failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Save user session locally
  Future<void> _saveUserLocally(String userId, String name, String phone, UserRole role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', userId);
    await prefs.setString('userName', name);
    await prefs.setString('userPhone', phone);
    await prefs.setString('userRole', role.name);
  }

  /// Load user session from local storage
  Future<bool> loadUserFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      final roleStr = prefs.getString('userRole');

      if (userId == null || roleStr == null) {
        return false;
      }

      final role = UserRole.values.firstWhere((e) => e.name == roleStr);

      if (role == UserRole.volunteer) {
        final volunteer = await FirestoreService.getVolunteer(userId);
        if (volunteer != null && volunteer.isActive) {
          _currentVolunteer = volunteer;
          _currentRole = UserRole.volunteer;
          notifyListeners();
          return true;
        }
      } else {
        final candidate = await FirestoreService.getCandidate(userId);
        if (candidate != null) {
          _currentCandidate = candidate;
          _currentRole = UserRole.candidate;
          notifyListeners();
          return true;
        }
      }

      return false;
    } catch (e) {
      return false;
    }
  }

  /// Logout
  Future<void> logout() async {
    try {
      await _auth.signOut();
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      _currentCandidate = null;
      _currentVolunteer = null;
      _currentRole = null;
      _verificationId = null;

      notifyListeners();
    } catch (e) {
      _error = 'Logout failed: $e';
      notifyListeners();
    }
  }

  /// Update candidate profile
  Future<bool> updateCandidateProfile({
    String? name,
    double? latitude,
    double? longitude,
    String? address,
  }) async {
    try {
      if (_currentCandidate == null) return false;

      _isLoading = true;
      notifyListeners();

      final updated = _currentCandidate!.copyWith(
        name: name,
        latitude: latitude,
        longitude: longitude,
        address: address,
        updatedAt: DateTime.now(),
      );

      await FirestoreService.saveCandidate(updated);
      _currentCandidate = updated;

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update profile: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Update volunteer online status
  Future<bool> updateVolunteerOnlineStatus(bool isOnline) async {
    try {
      if (_currentVolunteer == null) return false;

      await FirestoreService.updateVolunteerOnlineStatus(_currentVolunteer!.id, isOnline);

      _currentVolunteer = _currentVolunteer!.copyWith(
        isOnline: isOnline,
        lastActiveAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update status: $e';
      notifyListeners();
      return false;
    }
  }

  /// Update volunteer location
  Future<bool> updateVolunteerLocation(double latitude, double longitude) async {
    try {
      if (_currentVolunteer == null) return false;

      await FirestoreService.updateVolunteerLocation(_currentVolunteer!.id, latitude, longitude);

      _currentVolunteer = _currentVolunteer!.copyWith(
        latitude: latitude,
        longitude: longitude,
        updatedAt: DateTime.now(),
      );

      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update location: $e';
      notifyListeners();
      return false;
    }
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Register new candidate with email
  Future<bool> registerCandidate({
    required String name,
    required String email,
    required String phone,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      // Check if candidate already exists by email
      final existingCandidate = await FirestoreService.getCandidateByEmail(email);
      if (existingCandidate != null) {
        _error = 'Email already registered';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Create new candidate (use email as ID for now)
      final now = DateTime.now();
      final candidateId = 'C_${DateTime.now().millisecondsSinceEpoch}';

      final candidate = CandidateModel(
        id: candidateId,
        name: name,
        email: email,
        phone: phone,
        createdAt: now,
        updatedAt: now,
      );

      await FirestoreService.saveCandidate(candidate);

      _currentCandidate = candidate;
      _currentRole = UserRole.candidate;
      await _saveUserLocally(candidate.id, candidate.name, phone, UserRole.candidate);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Login candidate with email
  Future<bool> loginCandidateWithEmail(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final candidate = await FirestoreService.getCandidateByEmail(email);

      if (candidate == null) {
        _error = 'No account found with this email';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _currentCandidate = candidate;
      _currentRole = UserRole.candidate;
      await _saveUserLocally(candidate.id, candidate.name, candidate.phone, UserRole.candidate);

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Login failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
