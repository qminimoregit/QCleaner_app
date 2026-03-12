import 'dart:convert';
import 'dart:io';
import 'package:employee/auth/login_screen.dart';
import 'package:employee/utils/timezone_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthController extends GetxController {
  String? token;
  Map<String, dynamic>? userData;
  bool isLoading = true;
  bool isPhoneAuth = false;
  bool hasSeenOnboarding = false;
  bool initialized = false;
  DateTime? _sessionStart;
  
  static const sessionDuration = Duration(hours: 3); // Valid for 3 hours

  bool get isAuthenticated => token != null && !_isSessionExpired;

  bool get _isSessionExpired {
    if (_sessionStart == null) return true;
    return DateTime.now().isAfter(_sessionStart!.add(sessionDuration));
  }

  @override
  void onInit() {
    super.onInit();
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    try {
      // Reduced delay to 1 second for better UX
      await Future.delayed(const Duration(seconds: 10));
      
      await loadAuthState();
    } catch (e) {
      debugPrint('Initialization error: $e');
    } finally {
      initialized = true;
      isLoading = false;
      update();
    }
  }

  Future<void> loadAuthState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('auth_token');
      isPhoneAuth = prefs.getBool('is_phone_auth') ?? false;
      hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;

      final userDataString = prefs.getString('user_data');
      if (userDataString != null) {
        userData = jsonDecode(userDataString);
      }

      final sessionTimestamp = prefs.getString('session_start');
      if (sessionTimestamp != null) {
        _sessionStart = DateTime.tryParse(sessionTimestamp);
      }
    } catch (e) {
      debugPrint('Auth load error: $e');
    }
  }

Future<Map<String, dynamic>> emailLogin(String email, String password) async {
  try {
    isLoading = true;
    update();
    String timezone;
    try {
      timezone = await getDeviceTimezone();
      if (timezone.trim().isEmpty) throw Exception("Empty timezone");
    } catch (e) {
      timezone = "Asia/Colombo";
    }

    final response = await http.post(
      Uri.parse('https://clean.qldqualityclean.com.au/api/login'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'App-Timezone': timezone,
      },
      body: jsonEncode({
        'email': email,
        'password': password,
        'privacy_policy_accepted': '1',
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final user = data['user'];
      await _saveAuthData(
        token: data['token'],
        userData: user,
        isPhoneAuth: false,
      );
      return data; // <--- return user + token etc
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Login failed');
    }
  } catch (e) {
    debugPrint('Email login error: $e');
    rethrow;
  } finally {
    isLoading = false;
    update();
  }
}


  Future<void> phoneLogin({
    required String token,
    required Map<String, dynamic> userData,
  }) async {
    try {
      isLoading = true;
      update();

      await _saveAuthData(
        token: token,
        userData: userData,
        isPhoneAuth: true,
      );
    } catch (e) {
      debugPrint('Phone login error: $e');
      rethrow;
    } finally {
      isLoading = false;
      update();
    }
  }
  String getUserRole() {
  if (userData != null && userData!['role'] != null) {
    return userData!['role'].toString().toLowerCase();
  }
  return '';
}


Future<void> updateFcmToken(String fcmToken) async {
  final prefs = await SharedPreferences.getInstance();
  final savedAuthToken = prefs.getString('auth_token');

  try {
    // Get device timezone
    String timezone;
    try {
      timezone = await getDeviceTimezone();
      if (timezone.trim().isEmpty) throw Exception("Empty timezone");
    } catch (e) {
      timezone = "Asia/Brisbane"; // Default timezone
    }

    final response = await http.post(
      Uri.parse('https://clean.qldqualityclean.com.au/api/fcm-token'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $savedAuthToken',
        'App-Timezone': timezone, // Added timezone header
      },
      body: jsonEncode({
        'fcm_token': fcmToken,
      }),
    );

    if (response.statusCode == 200) {
      debugPrint('✅ FCM token updated on server');
    } else {
      debugPrint('❌ Failed to update FCM token: ${response.body}');
    }
  } catch (e) {
    debugPrint('❌ Error updating FCM token: $e');
  }
}

  Future<void> _saveAuthData({
    required String token,
    required Map<String, dynamic> userData,
    required bool isPhoneAuth,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionStart = DateTime.now().toIso8601String();

    await prefs.setString('auth_token', token);
    await prefs.setString('user_data', jsonEncode(userData));
    await prefs.setBool('is_phone_auth', isPhoneAuth);
    await prefs.setString('session_start', sessionStart);

    this.token = token;
    this.userData = userData;
    this.isPhoneAuth = isPhoneAuth;
    _sessionStart = DateTime.parse(sessionStart);
  }

  Future<Map<String, String>> getAuthHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('auth_token');
    final timezone = await getDeviceTimezone();

    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'App-Timezone': timezone, // Added timezone header
      if (savedToken != null && savedToken.isNotEmpty)
        'Authorization': 'Bearer $savedToken',
    };
  }

  Future<bool> isTokenValid() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('auth_token');
    return savedToken != null && savedToken.isNotEmpty && !_isSessionExpired;
  }

  Future<void> logout() async {
    try {
      isLoading = true;
      update();

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('auth_token');
      await prefs.remove('user_data');
      await prefs.remove('is_phone_auth');
      await prefs.remove('session_start');

      token = null;
      userData = null;
      isPhoneAuth = false;
      _sessionStart = null;
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<Map<String, dynamic>> getContractorProfile() async {
  try {
    if (token == null || token!.isEmpty) {
      await loadAuthState();
      if (token == null) {
        Get.offAll(() => const LoginScreen());
        return {'success': false, 'message': 'Not authenticated'};
      }
    }

    final headers = await getAuthHeaders();

    final response = await http.get(
      Uri.parse('https://clean.qldqualityclean.com.au/api/contractor-profile'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else if (response.statusCode == 401) {
      await logout();
      Get.offAll(() => LoginScreen());
      return {'success': false, 'message': 'Session expired'};
    } else {
      return {
        'success': false,
        'message': 'Failed to load profile: ${response.statusCode}'
      };
    }
  } catch (e) {
    Get.snackbar('Error', 'Failed to fetch profile');
    return {'success': false, 'message': e.toString()};
  }
}

Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data, {File? profilePicture}) async {
  try {

    
    final uri = Uri.parse('https://clean.qldqualityclean.com.au/api/contractor-profile');
    final headers = await getAuthHeaders();

    var request = http.MultipartRequest('POST', uri);
    request.headers.addAll(headers);

    // Add text fields
    data.forEach((key, value) {
      if (value != null) {
        if (value is List) {
          // For multi-selects, encode as JSON string
          request.fields[key] = json.encode(value);
        } else {
          request.fields[key] = value.toString();
        }
      }
    });

    // Add file if provided
    if (profilePicture != null) {
      request.files.add(
        await http.MultipartFile.fromPath('profile_picture', profilePicture.path),
      );
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final responseData = json.decode(response.body);
      return {'success': true, ...responseData};
    } else {
      return {'success': false, 'message': 'Update failed: ${response.body}'};
    }
  } catch (e) {
    return {'success': false, 'message': e.toString()};
  }
}

  Future<void> markOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('hasSeenOnboarding', true);
    hasSeenOnboarding = true;
    update();
  }

  bool get canRequestLeaves => isAuthenticated && !isPhoneAuth;
}