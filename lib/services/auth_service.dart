import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';

class AuthService extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;
  
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Register new user
  Future<bool> registerUser(UserModel user) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      // Determine collection based on volunteer status
      final collection = user.isVolunteer ? 'volunteers' : 'users';
      
      // Check if user already exists
      final existingUser = user.isVolunteer 
          ? await getVolunteerByEmail(user.email)
          : await getUserByEmail(user.email);
          
      if (existingUser != null) {
        _error = 'User with this email already exists';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      // Save user to appropriate Firestore collection
      await _firestore.collection(collection).doc(user.id).set(user.toMap());
      
      _currentUser = user;
      await _saveUserLocally(user);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error registering user: $e');
      _error = 'Registration failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Get user by email
  Future<UserModel?> getUserByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null;
      }
      
      return UserModel.fromMap(querySnapshot.docs.first.data());
    } catch (e) {
      print('Error getting user by email: $e');
      return null;
    }
  }
  
  // Get user by phone
  Future<UserModel?> getUserByPhone(String phone) async {
    try {
      final querySnapshot = await _firestore
          .collection('users')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null;
      }
      
      return UserModel.fromMap(querySnapshot.docs.first.data());
    } catch (e) {
      print('Error getting user by phone: $e');
      return null;
    }
  }
  
  // Get volunteer by email
  Future<UserModel?> getVolunteerByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection('volunteers')
          .where('email', isEqualTo: email.toLowerCase())
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null;
      }
      
      return UserModel.fromMap(querySnapshot.docs.first.data());
    } catch (e) {
      print('Error getting volunteer by email: $e');
      return null;
    }
  }
  
  // Get volunteer by phone
  Future<UserModel?> getVolunteerByPhone(String phone) async {
    try {
      final querySnapshot = await _firestore
          .collection('volunteers')
          .where('phone', isEqualTo: phone)
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        return null;
      }
      
      return UserModel.fromMap(querySnapshot.docs.first.data());
    } catch (e) {
      print('Error getting volunteer by phone: $e');
      return null;
    }
  }
  
  // Login user after OTP verification
  Future<bool> loginUser(String identifier, bool isEmail, bool isVolunteer) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      UserModel? user;
      
      if (isVolunteer) {
        // Get from volunteers collection
        if (isEmail) {
          user = await getVolunteerByEmail(identifier);
        } else {
          user = await getVolunteerByPhone(identifier);
        }
      } else {
        // Get from users collection
        if (isEmail) {
          user = await getUserByEmail(identifier);
        } else {
          user = await getUserByPhone(identifier);
        }
      }
      
      if (user == null) {
        _error = 'User not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      _currentUser = user;
      await _saveUserLocally(user);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error logging in user: $e');
      _error = 'Login failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
  
  // Save user locally
  Future<void> _saveUserLocally(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', user.id);
    await prefs.setString('userName', user.name);
    await prefs.setString('userEmail', user.email);
    await prefs.setString('userPhone', user.phone);
    await prefs.setString('userLocation', user.location);
    await prefs.setBool('isVolunteer', user.isVolunteer);
  }
  
  // Load user from local storage
  Future<bool> loadUserFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId');
      
      if (userId == null) {
        return false;
      }
      
      _currentUser = UserModel(
        id: userId,
        name: prefs.getString('userName') ?? '',
        email: prefs.getString('userEmail') ?? '',
        phone: prefs.getString('userPhone') ?? '',
        location: prefs.getString('userLocation') ?? '',
        isVolunteer: prefs.getBool('isVolunteer') ?? false,
      );
      
      notifyListeners();
      return true;
    } catch (e) {
      print('Error loading user from local: $e');
      return false;
    }
  }
  
  // Logout user
  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      
      _currentUser = null;
      notifyListeners();
    } catch (e) {
      print('Error logging out: $e');
    }
  }
  
  // Update user profile
  Future<bool> updateUserProfile(UserModel updatedUser) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();
      
      final collection = updatedUser.isVolunteer ? 'volunteers' : 'users';
      await _firestore.collection(collection).doc(updatedUser.id).update(updatedUser.toMap());
      
      _currentUser = updatedUser;
      await _saveUserLocally(updatedUser);
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error updating user profile: $e');
      _error = 'Update failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}