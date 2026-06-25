import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class OTPService {
  // IMPORTANT: Replace with your actual backend URL
  // Options for testing:
  // 1. For Android Emulator: http://10.0.2.2:3000
  // 2. For iOS Simulator: http://localhost:3000 or http://127.0.0.1:3000
  // 3. For Real Device on same WiFi: http://YOUR_COMPUTER_IP:3000
  // 4. For Production: https://your-backend-domain.com
  
  static const String baseUrl = 'https://voice-of-people-otp.onrender.com'; // Replace with your deployed URL
  
  // Add retry logic
  static const int maxRetries = 2;
  static const Duration connectionTimeout = Duration(seconds: 15);
  
  // Helper method to make HTTP requests with retry logic
  static Future<http.Response> _makeRequest(
    String url,
    Map<String, dynamic> body,
  ) async {
    int retryCount = 0;
    
    while (retryCount < maxRetries) {
      try {
        print('Attempt ${retryCount + 1} of $maxRetries');
        
        final response = await http.post(
          Uri.parse(url),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: jsonEncode(body),
        ).timeout(
          connectionTimeout,
          onTimeout: () {
            throw TimeoutException('Request timeout after ${connectionTimeout.inSeconds} seconds');
          },
        );
        
        return response;
      } on SocketException catch (e) {
        print('Socket error on attempt ${retryCount + 1}: $e');
        retryCount++;
        if (retryCount >= maxRetries) rethrow;
        await Future.delayed(Duration(seconds: 2)); // Wait before retry
      } on TimeoutException catch (e) {
        print('Timeout on attempt ${retryCount + 1}: $e');
        retryCount++;
        if (retryCount >= maxRetries) rethrow;
        await Future.delayed(Duration(seconds: 2)); // Wait before retry
      }
    }
    
    throw Exception('Failed after $maxRetries attempts');
  }
  
  // Send OTP via Email
  static Future<Map<String, dynamic>> sendEmailOTP(String email, String userName) async {
    try {
      print('=== EMAIL OTP REQUEST ===');
      print('Email: $email');
      print('Backend URL: $baseUrl/send-email-otp');
      print('Connection Timeout: ${connectionTimeout.inSeconds}s');
      
      // First, check server health
      final healthCheck = await checkServerHealth();
      if (healthCheck['success'] != true) {
        print('Server health check failed: ${healthCheck['message']}');
        return {
          'success': false,
          'message': 'Cannot connect to server. Please check:\n'
                    '1. Backend server is running\n'
                    '2. Backend URL is correct\n'
                    '3. Device can reach the server\n'
                    'Details: ${healthCheck['message']}',
        };
      }
      
      print('Server health check passed');
      
      final response = await _makeRequest(
        '$baseUrl/send-email-otp',
        {
          'email': email,
          'userName': userName,
        },
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      // Check if response is HTML (error page)
      if (response.body.trim().startsWith('<!DOCTYPE') || 
          response.body.trim().startsWith('<html')) {
        return {
          'success': false,
          'message': 'Backend service is not responding correctly. Please check if the server is running.',
        };
      }
      
      // Try to parse JSON
      Map<String, dynamic> data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        print('JSON parse error: $e');
        return {
          'success': false,
          'message': 'Invalid response from server. Got: ${response.body.substring(0, response.body.length > 100 ? 100 : response.body.length)}...',
        };
      }
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'OTP sent successfully',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to send OTP',
        };
      }
    } on TimeoutException catch (e) {
      print('Timeout error: $e');
      return {
        'success': false,
        'message': 'Connection timeout. Please check:\n'
                  '1. Your internet connection\n'
                  '2. Backend server is running\n'
                  '3. Backend URL is correct: $baseUrl',
      };
    } on SocketException catch (e) {
      print('Socket error: $e');
      return {
        'success': false,
        'message': 'Cannot connect to server. Please verify:\n'
                  '1. Backend is running on $baseUrl\n'
                  '2. Device and server are on same network\n'
                  '3. Firewall is not blocking the connection\n'
                  '4. For emulator, use http://10.0.2.2:3000',
      };
    } on FormatException catch (e) {
      print('Format error: $e');
      return {
        'success': false,
        'message': 'Server returned invalid data. The backend may be down or misconfigured.',
      };
    } catch (e) {
      print('Error sending email OTP: $e');
      return {
        'success': false,
        'message': 'Unexpected error: ${e.toString()}',
      };
    }
  }
  
  // Send OTP via SMS
  static Future<Map<String, dynamic>> sendSMSOTP(String phone, String userName) async {
    try {
      print('=== SMS OTP REQUEST ===');
      print('Phone: $phone');
      print('Backend URL: $baseUrl/send-sms-otp');
      
      // Check server health
      final healthCheck = await checkServerHealth();
      if (healthCheck['success'] != true) {
        print('Server health check failed');
        return {
          'success': false,
          'message': 'Cannot connect to server. Please check backend is running.',
        };
      }
      
      final response = await _makeRequest(
        '$baseUrl/send-sms-otp',
        {
          'phone': phone,
          'userName': userName,
        },
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      // Check if response is HTML
      if (response.body.trim().startsWith('<!DOCTYPE') || 
          response.body.trim().startsWith('<html')) {
        return {
          'success': false,
          'message': 'Backend service is not responding correctly.',
        };
      }
      
      Map<String, dynamic> data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        return {
          'success': false,
          'message': 'Invalid response from server.',
        };
      }
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'OTP sent successfully',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Failed to send OTP',
        };
      }
    } on TimeoutException catch (e) {
      print('Timeout error: $e');
      return {
        'success': false,
        'message': 'Connection timeout. Please check your connection and backend server.',
      };
    } on SocketException catch (e) {
      print('Socket error: $e');
      return {
        'success': false,
        'message': 'Cannot connect to server at $baseUrl',
      };
    } catch (e) {
      print('Error sending SMS OTP: $e');
      return {
        'success': false,
        'message': 'Unexpected error: ${e.toString()}',
      };
    }
  }
  
  // Verify OTP
  static Future<Map<String, dynamic>> verifyOTP(String identifier, String otp) async {
    try {
      print('=== OTP VERIFICATION ===');
      print('Identifier: $identifier');
      print('OTP: $otp');
      
      final response = await _makeRequest(
        '$baseUrl/verify-otp',
        {
          'identifier': identifier,
          'otp': otp,
        },
      );
      
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      
      // Check if response is HTML
      if (response.body.trim().startsWith('<!DOCTYPE') || 
          response.body.trim().startsWith('<html')) {
        return {
          'success': false,
          'message': 'Backend service is not responding correctly.',
        };
      }
      
      Map<String, dynamic> data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        return {
          'success': false,
          'message': 'Invalid response from server.',
        };
      }
      
      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'OTP verified successfully',
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid OTP',
          'attemptsLeft': data['attemptsLeft'],
        };
      }
    } on TimeoutException catch (e) {
      print('Timeout error: $e');
      return {
        'success': false,
        'message': 'Connection timeout. Please try again.',
      };
    } on SocketException catch (e) {
      print('Socket error: $e');
      return {
        'success': false,
        'message': 'Cannot connect to server.',
      };
    } catch (e) {
      print('Error verifying OTP: $e');
      return {
        'success': false,
        'message': 'Unexpected error: ${e.toString()}',
      };
    }
  }
  
  // Check server health
  static Future<Map<String, dynamic>> checkServerHealth() async {
    try {
      print('=== SERVER HEALTH CHECK ===');
      print('URL: $baseUrl/health');
      
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 10));
      
      print('Health check status: ${response.statusCode}');
      print('Health check body: ${response.body}');
      
      if (response.statusCode == 200) {
        try {
          final data = jsonDecode(response.body);
          return {
            'success': true,
            'message': 'Server is healthy',
            'data': data,
          };
        } catch (e) {
          return {
            'success': false,
            'message': 'Server is responding but not with valid JSON',
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server returned status: ${response.statusCode}',
        };
      }
    } on TimeoutException catch (e) {
      print('Health check timeout: $e');
      return {
        'success': false,
        'message': 'Server health check timeout',
      };
    } on SocketException catch (e) {
      print('Health check socket error: $e');
      return {
        'success': false,
        'message': 'Cannot reach server at $baseUrl',
      };
    } catch (e) {
      print('Server health check failed: $e');
      return {
        'success': false,
        'message': 'Health check failed: ${e.toString()}',
      };
    }
  }
}