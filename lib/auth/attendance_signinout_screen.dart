import 'dart:math';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/pages/attendance_dashboard.dart';
import 'package:employee/pages/onboarding_screen.dart';
import 'package:employee/pages/subcontractor_dashboard.dart';
import 'package:employee/utils/timezone_helper.dart';
import 'package:employee/widgets/qr_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:camera/camera.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:image/image.dart'
    as img; // CHANGED: separate alias for image package
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';

class AttendanceSignInOutScreen extends StatefulWidget {
  @override
  _AttendanceSignInOutScreenState createState() =>
      _AttendanceSignInOutScreenState();
}

class _AttendanceSignInOutScreenState extends State<AttendanceSignInOutScreen> {
  final themedata = Get.put(AttendanceThemecontroler());
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = false;
  String _errorMessage = '';
  CameraController? _cameraController;
  String? _selectedCountryCode = '+61'; // Default to Australia
  bool _isCameraReady = false;
  bool _showCamera = false;
  bool _isSigningOut = false;
  Map<String, dynamic>? _userData;
  Map<String, dynamic>? _activeSession;
  Map<String, dynamic>? _jobData;
  String? _jobType;
  List<dynamic> _tasks = [];
  final ImagePicker _picker = ImagePicker();
  String? _earlySignoutReason;
  String? _lateSignoutReason;

  DateTime? parseBackendDateTime(String? dateStr, String? timeStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    // Try ISO 8601 parse directly
    try {
      return DateTime.parse(dateStr);
    } catch (_) {}

    if (timeStr != null && timeStr.isNotEmpty) {
      try {
        return DateTime.parse("$dateStr $timeStr");
      } catch (_) {}
      try {
        return DateTime.parse("${dateStr}T${timeStr}");
      } catch (_) {}
    }
    return null;
  }

  final Map<String, String> _countryCodes = {
    'AU': '+61',
    'SL': '+94',
    'IN': '+91',
    'US': '+1',
    'GB': '+44',
    'CA': '+1',
    'NZ': '+64',
    'SG': '+65',
    'PH': '+63',
    'MY': '+60',
    'ID': '+62',
    'TH': '+66',
    'JP': '+81',
    'KR': '+82',
  };

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw Exception('No cameras found');
      }

      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      if (_cameraController != null) {
        await _cameraController!.dispose();
      }

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );

      await _cameraController!.initialize().then((_) {
        if (!mounted) return;
        setState(() {
          _isCameraReady = true;
        });
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Camera error: ${e.toString()}';
        _isCameraReady = false;
      });
      Get.snackbar('Camera Error', _errorMessage);
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _verifyPhone() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Get device timezone, fallback to Asia/Colombo
      String timezone;
      try {
        timezone = await getDeviceTimezone();
        if (timezone.trim().isEmpty) throw Exception("Empty timezone");
      } catch (e) {
        timezone = "Asia/Colombo";
      }

      // Normalize phone number
      String phone = _phoneController.text.trim();
      String normalizedPhone;
      if (phone.startsWith('+')) {
        normalizedPhone = phone;
      } else if (phone.startsWith('0')) {
        normalizedPhone =
            '${_selectedCountryCode ?? '+61'}${phone.substring(1)}';
      } else if (phone.length >= 6) {
        normalizedPhone = '${_selectedCountryCode ?? '+61'}$phone';
      } else {
        setState(() {
          _errorMessage = 'Invalid phone number format';
          _isLoading = false;
        });
        return;
      }

      final uri = Uri.parse(
        'https://clean.qldqualityclean.com.au/api/api/verify-phone',
      );
      final headers = {
        'Content-Type': 'application/json',
        'App-Timezone': timezone,
      };
      final payload = {'phone': normalizedPhone};

      // Call backend
      final response = await http.post(
        uri,
        headers: headers,
        body: jsonEncode(payload),
      );
      final status = response.statusCode;
      final body = response.body;

      if (body.trim().isEmpty) {
        setState(() => _errorMessage = 'Empty response from server.');
        Get.snackbar(
          'Error',
          _errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      final responseData = jsonDecode(body);
      print('API RESPONSE: $responseData');

      // Handle 400 errors - early/late signout scenarios
      if (status == 400) {
        final earlySignout = responseData['early_signout'] == true;
        final lateSignout = responseData['late_signout'] == true;
        final message =
            responseData['message'] ?? 'Additional information required';
        final scheduledTime =
            responseData['scheduled_signout'] ??
            responseData['max_allowed_signout'];

        print(
          '⚠️ 400 Response from verify-phone: early=$earlySignout, late=$lateSignout',
        );

        if (earlySignout || lateSignout) {
          // Store the session data so we can use it after getting the reason
          setState(() {
            _userData = responseData['data']?['user'];
            _jobData = responseData['data']?['assigned_jobs']?.first;
            _jobType = _jobData?['type'] ?? '';
            _activeSession = responseData['data']?['active_session'];
            _isSigningOut = true;
            _tasks = [];
            _isLoading = false;
          });

          // Show the appropriate dialog
          if (earlySignout) {
            await _showEarlySignoutReasonDialog(scheduledTime);
          } else if (lateSignout) {
            await _showLateSignoutReasonDialog(scheduledTime);
          }

          // After dialog is dismissed with reason, proceed to camera
          if ((_earlySignoutReason != null &&
                  _earlySignoutReason!.isNotEmpty) ||
              (_lateSignoutReason != null && _lateSignoutReason!.isNotEmpty)) {
            _showCameraScreen();
          }
          return;
        } else {
          // Generic 400 error
          setState(() {
            _errorMessage = message;
            _isLoading = false;
          });
          Get.snackbar(
            'Error',
            message,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
          );
          return;
        }
      }

      // Handle non-200 responses
      if (status != 200) {
        final message =
            responseData['message'] ?? 'Server returned error: $status';
        setState(() {
          _errorMessage = message;
          _isLoading = false;
        });
        Get.snackbar(
          'Error',
          message,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // Check for jobs
      final assignedJobs = responseData['data']?['assigned_jobs'] ?? [];
      if (assignedJobs.isEmpty) {
        setState(() {
          _errorMessage = "No jobs assigned to you at this time.";
          _isLoading = false;
        });
        Get.snackbar(
          'No Jobs',
          _errorMessage,
          backgroundColor: Colors.orange,
          colorText: Colors.white,
        );
        return;
      }

      // Match current location to the nearest job within 100m
      final position = await _getCurrentLocation();
      if (position == null) {
        setState(() {
          _errorMessage = 'Could not fetch location for job matching.';
          _isLoading = false;
        });
        Get.snackbar(
          'Location Error',
          _errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      double minDistance = double.infinity;
      Map<String, dynamic>? nearestJob;
      for (final job in assignedJobs) {
        final lat = job['latitude'];
        final lon = job['longitude'];
        if (lat != null && lon != null) {
          final distance = _calculateDistance(
            position.latitude,
            position.longitude,
            double.tryParse(lat.toString()) ?? 0.0,
            double.tryParse(lon.toString()) ?? 0.0,
          );
          if (distance < minDistance) {
            minDistance = distance;
            nearestJob = job;
          }
        }
      }

      if (nearestJob != null && minDistance <= 200) {
        print('Matched job: ${nearestJob['id']} at $minDistance m');

        // Build tasks ONLY for the current job // CHANGED: filter tasks by job
        List<Map<String, dynamic>> tasks = [];
        final hasActiveSession =
            responseData['data']?['has_active_session'] == true;
        final assignmentsList = responseData['data']?['assignments'];

        if (hasActiveSession &&
            assignmentsList != null &&
            assignmentsList is List) {
          // Prefer job id from the active session if present
          final session =
              responseData['data']?['active_session'] as Map<String, dynamic>?;
          final currentJobId =
              (session?['job_id'] ?? nearestJob['id'])?.toString();
          final currentWorkOrder = nearestJob['work_order_number']?.toString();
          final currentLocationId = nearestJob['location_id']?.toString();

          final filteredAssignments = assignmentsList.where((t) {
            final tJobId =
                (t['job_id'] ??
                        t['project_id'] ??
                        t['jobId'] ??
                        t['assignment_job_id'])
                    ?.toString();
            if (currentJobId != null && tJobId != null) {
              return tJobId == currentJobId;
            }
            final tWO = t['work_order_number']?.toString();
            if (currentWorkOrder != null && tWO != null) {
              return tWO == currentWorkOrder;
            }
            final tLoc =
                (t['location_id'] ?? t['project_location_id'])?.toString();
            if (currentLocationId != null && tLoc != null) {
              return tLoc == currentLocationId;
            }
            return false; // exclude if uncertain
          });

          tasks = List<Map<String, dynamic>>.from(
            filteredAssignments.map(
              (task) => {
                'id': task['id'],
                'description': task['task_description'] ?? 'Task',
                'completed': task['completed'] ?? false,
                'photo': null,
                'is_recurring':
                    task['is_recurring'] == true || task['is_recurring'] == 1,
                'recurring_type': task['recurring_type'],
                'recurring_days': task['recurring_days'],
                'recurring_end_date': task['recurring_end_date'],
                'job_id':
                    (task['job_id'] ??
                        task['project_id'] ??
                        task['jobId'] ??
                        task['assignment_job_id']),
              },
            ),
          );
        }

        setState(() {
          _userData = responseData['data']['user'];
          _jobData = nearestJob;
          _jobType = nearestJob?['type'] ?? '';
          _activeSession = responseData['data']['active_session'];
          _isSigningOut = hasActiveSession;
          _tasks = tasks; // CHANGED: tasks scoped to the signed-in job only
        });

        _showCameraScreen();
      } else {
        setState(() {
          _errorMessage =
              "You are not at any assigned job site. Please go to site and try again.";
          _isLoading = false;
        });
        Get.snackbar(
          'Not on Site',
          _errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }
    } catch (e) {
      setState(() => _errorMessage = 'Network error: $e');
      Get.snackbar(
        'Network Error',
        _errorMessage,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showCameraScreen() {
    setState(() {
      _showCamera = false;
      _isCameraReady = false;
    });

    Future.delayed(Duration(milliseconds: 300), () async {
      await _initializeCamera();
      if (!mounted) return;

      setState(() {
        _showCamera = true;
      });
    });
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371000; // Earth radius in meters

    double dLat = (lat2 - lat1) * (math.pi / 180.0);
    double dLon = (lon2 - lon1) * (math.pi / 180.0);

    double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * (math.pi / 180.0)) *
            math.cos(lat2 * (math.pi / 180.0)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  Future<String?> _showEarlySignOutReasonDialog() async {
    TextEditingController controller = TextEditingController();
    return await Get.dialog<String>(
      AlertDialog(
        title: Text('Early Sign Out'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Please enter the reason for early sign out',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: null),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: controller.text),
            child: Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<String?> _showLateSignOutReasonDialog() async {
    TextEditingController controller = TextEditingController();
    return await Get.dialog<String>(
      AlertDialog(
        title: Text('Late Sign Out'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Please enter the reason for late sign out',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: null),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Get.back(result: controller.text),
            child: Text('Submit'),
          ),
        ],
      ),
    );
  }

  Future<String> getLocationName(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        return [
          if (placemark.name != null && placemark.name!.isNotEmpty)
            placemark.name,
          if (placemark.locality != null && placemark.locality!.isNotEmpty)
            placemark.locality,
          if (placemark.administrativeArea != null &&
              placemark.administrativeArea!.isNotEmpty)
            placemark.administrativeArea,
          if (placemark.country != null && placemark.country!.isNotEmpty)
            placemark.country,
        ].whereType<String>().join(', ');
      }
      return "";
    } catch (e) {
      return ""; // fallback if geocoding fails
    }
  }

  Future<File> _addTextToImage({
    required File originalImage,
    required String mainLabel,
    required double? latitude,
    required double? longitude,
    required DateTime dateTime,
  }) async {
    final bytes = await originalImage.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) throw Exception('Failed to decode image');
    img.Image image = decoded;

    final timeString =
        "${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')} ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}:${dateTime.second.toString().padLeft(2, '0')}";

    // Get location name instead of coordinates
    String locationString = "";
    if (latitude != null && longitude != null) {
      locationString = await getLocationName(latitude, longitude);
      if (locationString.isEmpty) {
        locationString =
            "Lat: ${latitude.toStringAsFixed(6)}, Lng: ${longitude.toStringAsFixed(6)}";
      }
    }

    final overlay = "$mainLabel\n$timeString\n$locationString";

    int boxHeight = 80;

    // Draw translucent box
    img.fillRect(
      image,
      x1: 0,
      y1: image.height - boxHeight - 10,
      x2: image.width,
      y2: image.height,
      color: img.ColorRgba8(0, 0, 0, 120),
    );

    // Draw overlay text
    img.drawString(
      image,
      overlay,
      font: img.arial24,
      x: 12,
      y: image.height - boxHeight,
      color: img.ColorRgba8(255, 255, 255, 255),
    );

    final tempDir = await getTemporaryDirectory();
    final outPath =
        '${tempDir.path}/selfie_overlay_${DateTime.now().millisecondsSinceEpoch}.jpg';
    return File(outPath)..writeAsBytesSync(img.encodeJpg(image, quality: 95));
  }

  /// 🟢 CAPTURE SELFIE AND HANDLE EARLY SIGN-OUT LOGIC
  Future<void> _captureSelfie() async {
    if (!_isCameraReady || _cameraController == null) {
      setState(() => _errorMessage = 'Camera not ready');
      return;
    }

    // Task completion dialog (if needed)
    if (_isSigningOut && _tasks.isNotEmpty) {
      final completed = await _showTaskCompletionDialog();
      if (!completed) return;
    }

    _earlySignoutReason = null;
    _lateSignoutReason = null;

    if (_isSigningOut && _activeSession != null && _jobData != null) {
      final signInDateStr = _activeSession?['start_date']?.toString() ?? '';
      final signInTimeStr = _activeSession?['start_time']?.toString() ?? '';
      final allocatedHours =
          double.tryParse(_jobData?['allocated_hours']?.toString() ?? '0') ?? 0;

      print('🕓 Raw signInDateStr: $signInDateStr');
      print('🕓 Raw signInTimeStr: $signInTimeStr');
      print('⏳ Allocated hours: $allocatedHours');

      final signInDateTime = parseBackendDateTime(signInDateStr, signInTimeStr);
      if (signInDateTime != null && allocatedHours > 0) {
        final scheduledSignOut = signInDateTime.add(
          Duration(minutes: (allocatedHours * 60).round()),
        );
        final maxAllowedSignOut = scheduledSignOut.add(Duration(minutes: 30));
        final now = DateTime.now();
        print(
          '🟢 Now: $now | Scheduled sign-out: $scheduledSignOut | Max allowed: $maxAllowedSignOut',
        );

        if (now.isBefore(scheduledSignOut)) {
          // Early sign-out
          final reason = await _showEarlySignOutReasonDialog();
          if (reason == null || reason.trim().isEmpty) {
            Get.snackbar(
              'Required',
              'Please provide a reason for early sign out.',
            );
            return;
          }
          _earlySignoutReason = reason.trim();
        } else if (now.isAfter(
          scheduledSignOut.add(const Duration(minutes: 30)),
        )) {
          // Late sign-out (AFTER 30 MIN grace period)
          final reason = await _showLateSignOutReasonDialog();
          if (reason == null || reason.trim().isEmpty) {
            Get.snackbar(
              'Required',
              'Please provide a reason for late sign out.',
            );
            return;
          }
          _lateSignoutReason = reason.trim();
        } else {
          // Normal sign-out within 30 min grace period – no reason needed
        }
      }
    }

    setState(() => _isLoading = true);

    try {
      final image = await _cameraController!.takePicture();
      final imageFile = File(image.path);
      if (!await imageFile.exists())
        throw Exception('Captured image file not found');

      // Get current location and time
      final position = await _getCurrentLocation();
      final now = DateTime.now();

      // Overlay text (sign-in/out, time, location)
      final selfieWithOverlay = await _addTextToImage(
        originalImage: imageFile,
        mainLabel: _isSigningOut ? "Sign-out" : "Sign-in",
        latitude: position?.latitude,
        longitude: position?.longitude,
        dateTime: now,
      );

      // Compress the image before encoding
      final compressedImage = await _compressImage(
        selfieWithOverlay,
        quality: 75,
      );
      final bytes = await compressedImage.readAsBytes();
      final base64Image = base64Encode(bytes);

      if (_isSigningOut) {
        await _submitSignOut(base64Image);
      } else {
        await _submitSignIn(base64Image);
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Camera error: ${e.toString()}';
        _isLoading = false;
      });
      Get.snackbar(
        'Error',
        _errorMessage,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<bool> _showTaskCompletionDialog() async {
    List<Map<String, dynamic>> localTasks = List<Map<String, dynamic>>.from(
      _tasks,
    );

    return await Get.dialog<bool>(
          StatefulBuilder(
            builder: (context, setDialogState) {
              final theme = Theme.of(context);
              final completedCount =
                  localTasks.where((t) => t['photo'] != null).length;
              final totalCount = localTasks.length;
              final progress =
                  totalCount > 0 ? completedCount / totalCount : 0.0;

              return Dialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Container(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.of(context).size.height * 0.75,
                    maxWidth: 500,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header with gradient
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              theme.colorScheme.primary,
                              theme.colorScheme.primary.withOpacity(0.8),
                            ],
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            topRight: Radius.circular(20),
                          ),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.task_alt,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Complete Your Tasks',
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Add photos for all tasks before signing out',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.white.withOpacity(0.9),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Progress bar
                            Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Progress',
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.9),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                    Text(
                                      '$completedCount of $totalCount completed',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    backgroundColor: Colors.white.withOpacity(
                                      0.3,
                                    ),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      completedCount == totalCount
                                          ? Colors.greenAccent
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Task list
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.all(16),
                          itemCount: localTasks.length,
                          itemBuilder: (context, index) {
                            final task = localTasks[index];
                            final hasPhoto = task['photo'] != null;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color:
                                    hasPhoto
                                        ? Colors.green.withOpacity(0.05)
                                        : theme.colorScheme.surface,
                                border: Border.all(
                                  color:
                                      hasPhoto
                                          ? Colors.green.withOpacity(0.3)
                                          : theme.dividerColor,
                                  width: 1.5,
                                ),
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Task header with number and status
                                    Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color:
                                                hasPhoto
                                                    ? Colors.green
                                                    : theme.colorScheme.primary
                                                        .withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: Center(
                                            child:
                                                hasPhoto
                                                    ? const Icon(
                                                      Icons.check,
                                                      color: Colors.white,
                                                      size: 18,
                                                    )
                                                    : Text(
                                                      '${index + 1}',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            theme
                                                                .colorScheme
                                                                .primary,
                                                      ),
                                                    ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            task['description'] ??
                                                'Task ${index + 1}',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 15,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                        if (hasPhoto)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.green,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Text(
                                              'Done',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),

                                    // Photo preview or add button
                                    if (hasPhoto)
                                      Container(
                                        height: 120,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: Border.all(
                                            color: Colors.green.withOpacity(
                                              0.3,
                                            ),
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Image.file(
                                                File(
                                                  (task['photo'] as XFile).path,
                                                ),
                                                fit: BoxFit.cover,
                                              ),
                                              Positioned(
                                                top: 8,
                                                right: 8,
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withOpacity(0.6),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  child: IconButton(
                                                    icon: const Icon(
                                                      Icons.camera_alt,
                                                      color: Colors.white,
                                                      size: 20,
                                                    ),
                                                    onPressed: () async {
                                                      final image =
                                                          await _picker
                                                              .pickImage(
                                                                source:
                                                                    ImageSource
                                                                        .camera,
                                                              );
                                                      if (image != null) {
                                                        setDialogState(() {
                                                          localTasks[index]['photo'] =
                                                              image;
                                                        });
                                                      }
                                                    },
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      )
                                    else
                                      OutlinedButton.icon(
                                        icon: Icon(
                                          Icons.camera_alt,
                                          color: theme.colorScheme.primary,
                                        ),
                                        label: const Text('Add Photo'),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          side: BorderSide(
                                            color: theme.colorScheme.primary,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                        ),
                                        onPressed: () async {
                                          final image = await _picker.pickImage(
                                            source: ImageSource.camera,
                                          );
                                          if (image != null) {
                                            setDialogState(() {
                                              localTasks[index]['photo'] =
                                                  image;
                                            });
                                          }
                                        },
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      // Action buttons
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surface,
                          border: Border(
                            top: BorderSide(
                              color: theme.dividerColor,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Get.back(result: false),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text(
                                  'Cancel',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: ElevatedButton(
                                onPressed: () {
                                  final allHavePhotos = localTasks.every(
                                    (t) => t['photo'] != null,
                                  );

                                  if (allHavePhotos) {
                                    for (var t in localTasks) {
                                      t['completed'] = true;
                                    }
                                    setState(() {
                                      _tasks = localTasks;
                                    });
                                    Get.back(result: true);
                                  } else {
                                    Get.snackbar(
                                      'Incomplete Tasks',
                                      'Please add a photo for every task before continuing.',
                                      backgroundColor: Colors.orange,
                                      colorText: Colors.white,
                                      icon: const Icon(
                                        Icons.warning_amber_rounded,
                                        color: Colors.white,
                                      ),
                                      duration: const Duration(seconds: 3),
                                    );
                                  }
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      completedCount == totalCount
                                          ? Colors.green
                                          : theme.colorScheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 14,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (completedCount == totalCount)
                                      const Icon(Icons.check_circle, size: 20),
                                    if (completedCount == totalCount)
                                      const SizedBox(width: 8),
                                    const Text(
                                      'Continue',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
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
            },
          ),
          barrierDismissible: false,
        ) ??
        false;
  }

  Future<File> _compressImage(File file, {int quality = 70}) async {
    try {
      print('📦 Original image size: ${await file.length()} bytes');

      // Read image
      final bytes = await file.readAsBytes();
      final image = img.decodeImage(bytes);

      if (image == null) {
        print('⚠️ Failed to decode image, returning original');
        return file;
      }

      // Resize if too large (max width 1920px)
      img.Image resized = image;
      if (image.width > 1920) {
        resized = img.copyResize(image, width: 1920);
        print(
          '🔄 Resized image from ${image.width}x${image.height} to ${resized.width}x${resized.height}',
        );
      }

      // Compress
      final compressed = img.encodeJpg(resized, quality: quality);

      // Save to temp file
      final tempDir = await getTemporaryDirectory();
      final targetPath =
          '${tempDir.path}/compressed_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final compressedFile = File(targetPath);
      await compressedFile.writeAsBytes(compressed);

      print(
        '✅ Compressed image size: ${compressed.length} bytes (${((1 - compressed.length / bytes.length) * 100).toStringAsFixed(1)}% reduction)',
      );
      return compressedFile;
    } catch (e) {
      print('❌ Compression error: $e, returning original file');
      return file;
    }
  }

  Future<Position?> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        Get.snackbar('Location Required', 'Location permission denied');
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      Get.snackbar(
        'Location Required',
        'Location permission permanently denied',
      );
      return null;
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  Future<void> _submitSignIn(String base64Image) async {
    final timezone = await getDeviceTimezone();
    final position = await _getCurrentLocation();
    print("🕓 Sending Timezone: $timezone");

    try {
      setState(() => _isLoading = true);

      final url = Uri.parse(
        'https://clean.qldqualityclean.com.au/api/api/verify-selfie',
      );
      final bodyPayload = {
        'user_id': _userData!['id'],
        'job_id': _jobData!['id'],
        'job_type': _jobType!,
        'selfie_image': base64Image,
        'latitude': position?.latitude,
        'longitude': position?.longitude,
      };

      print("📡 Sending POST to $url");
      print("📤 Payload: $bodyPayload");

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json', 'App-Timezone': timezone},
        body: jsonEncode(bodyPayload),
      );

      final status = response.statusCode;
      final responseBody = response.body;
      final contentType = response.headers['content-type'] ?? '';

      print("📥 Response Status: $status");
      print("📥 Content-Type: $contentType");
      print("📥 Raw Body: '$responseBody'");

      if (responseBody.trim().isEmpty) {
        throw Exception("Empty response from server. Check Laravel logs.");
      }

      if (!contentType.contains('application/json')) {
        throw Exception(
          "Invalid response format. Expected JSON, got: $contentType",
        );
      }

      Map<String, dynamic> responseData;
      try {
        responseData = jsonDecode(responseBody);
      } catch (e) {
        print("❌ JSON Decode Error: ${e.toString()}");
        throw Exception("Invalid JSON response: ${e.toString()}");
      }

      if (status == 200 && responseData['success'] == true) {
        final authController = Get.find<AuthController>();

        await authController.phoneLogin(
          token: responseData['token'] ?? 'phone_auth_temp_token',
          userData: _userData!,
        );

        print("✅ Sign-in success. Navigating to dashboard...");

        Get.snackbar(
          'Success',
          'Signed in successfully!',
          backgroundColor: Colors.green,
          colorText: Colors.white,
          duration: const Duration(seconds: 2),
        );

        await Future.delayed(const Duration(milliseconds: 1500));
        Get.offAll(() => OnboardingScreen());
      } else {
        final message = responseData['message'] ?? 'Sign in failed';
        print("⚠️ Sign-in failed: $message");
        throw Exception(message);
      }
    } on SocketException {
      _errorMessage = 'No internet connection';
      print("📡 SocketException: $_errorMessage");
    } on TimeoutException {
      _errorMessage = 'Connection timeout';
      print("⏱ TimeoutException: $_errorMessage");
    } on FormatException {
      _errorMessage = 'Invalid server response';
      print("❌ FormatException: $_errorMessage");
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      print("❌ General Error: $_errorMessage");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }

      if (_errorMessage.isNotEmpty) {
        Get.snackbar(
          'Error',
          _errorMessage,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    }
  }

  // Add this helper to your _AttendanceSignInOutScreenState class:
  void goToDashboardByRole(dynamic role) {
    final roleStr = (role ?? '').toString().toLowerCase();
    switch (roleStr) {
      case 'contractor':
        Get.offAll(() => HRDashboard());
        break;
      case 'subcontractor':
        Get.offAll(() => SubcontractorDashboard());
        break;
      default:
        Get.offAll(() => HRDashboard());
        break;
    }
  }

  Future<void> _showEarlySignoutReasonDialog(String? scheduledTime) async {
    final TextEditingController reasonController = TextEditingController();

    String formattedTime = 'scheduled time';
    if (scheduledTime != null && scheduledTime.isNotEmpty) {
      try {
        final dt = DateTime.parse(scheduledTime);
        formattedTime = DateFormat('h:mm a').format(dt);
      } catch (e) {
        print('Error parsing scheduled time: $e');
      }
    }

    await Get.dialog(
      AlertDialog(
        title: const Text('Early Sign Out'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are signing out before your scheduled time ($formattedTime).',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Text(
              'Please provide a reason:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter reason for early sign out',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              reasonController.dispose();
              Get.back();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                Get.snackbar(
                  'Required',
                  'Please provide a reason for early sign out',
                  backgroundColor: Colors.orange,
                  colorText: Colors.white,
                );
                return;
              }
              setState(() {
                _earlySignoutReason = reason;
              });
              reasonController.dispose();
              Get.back();

              // Retry sign out with reason
              _retrySignOut();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  Future<void> _showLateSignoutReasonDialog(String? scheduledTime) async {
    final TextEditingController reasonController = TextEditingController();

    String formattedTime = 'scheduled time';
    if (scheduledTime != null && scheduledTime.isNotEmpty) {
      try {
        final dt = DateTime.parse(scheduledTime);
        formattedTime = DateFormat('h:mm a').format(dt);
      } catch (e) {
        print('Error parsing scheduled time: $e');
      }
    }

    await Get.dialog(
      AlertDialog(
        title: const Text('Late Sign Out'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You are signing out after your scheduled time ($formattedTime).',
              style: const TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Text(
              'Please provide a reason:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Enter reason for late sign out',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              reasonController.dispose();
              Get.back();
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) {
                Get.snackbar(
                  'Required',
                  'Please provide a reason for late sign out',
                  backgroundColor: Colors.orange,
                  colorText: Colors.white,
                );
                return;
              }
              setState(() {
                _lateSignoutReason = reason;
              });
              reasonController.dispose();
              Get.back();

              // Retry sign out with reason
              _retrySignOut();
            },
            child: const Text('Submit'),
          ),
        ],
      ),
      barrierDismissible: false,
    );
  }

  Future<void> _retrySignOut() async {
    // Capture the selfie from camera
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      Get.snackbar(
        'Error',
        'Camera not ready. Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
      return;
    }

    try {
      setState(() => _isLoading = true);

      final image = await _cameraController!.takePicture();
      final bytes = await image.readAsBytes();
      final base64Image = base64Encode(bytes);

      await _submitSignOut(base64Image);
    } catch (e) {
      print('Error retrying sign out: $e');
      setState(() => _isLoading = false);
      Get.snackbar(
        'Error',
        'Failed to capture image: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _submitSignOut(String base64Image) async {
    try {
      setState(() => _isLoading = true);

      final authController = Get.find<AuthController>();
      final headers = await authController.getAuthHeaders();
      final timezone = await getDeviceTimezone();
      final position = await _getCurrentLocation();

      // Print device and UTC time
      final nowLocal = DateTime.now();
      final nowUTC = DateTime.now().toUtc();
      final formattedLocal = DateFormat('yyyy-MM-dd HH:mm:ss').format(nowLocal);
      final isoUTC = nowUTC.toIso8601String();
      print("🕓 Local: $formattedLocal | UTC: $isoUTC | Timezone: $timezone");

      headers['App-Timezone'] = timezone;

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('https://clean.qldqualityclean.com.au/api/api/signout'),
      );
      request.headers.addAll(headers);

      final logId = _activeSession?['id'];
      if (logId == null) throw Exception('Active session ID not found');
      request.fields['log_id'] = logId.toString();
      request.fields['selfie_image'] = base64Image;
      request.fields['latitude'] =
          position != null ? position.latitude.toString() : '';
      request.fields['longitude'] =
          position != null ? position.longitude.toString() : '';
      request.fields['sign_out_time'] =
          formattedLocal; // CHANGE to match backend expectation

      if (_earlySignoutReason != null && _earlySignoutReason!.isNotEmpty) {
        request.fields['early_signout_reason'] = _earlySignoutReason!;
      }

      if (_lateSignoutReason != null && _lateSignoutReason!.isNotEmpty) {
        request.fields['late_signout_reason'] = _lateSignoutReason!;
      }

      // Build list of completed IDs (as strings)
      final completedTasks =
          _tasks
              .where((t) => t['completed'] == true)
              .map((t) => (t['id'] ?? '').toString())
              .where((id) => id.isNotEmpty)
              .toList();

      // 🔒 Guard: must complete ALL tasks (each with a photo)
      final allHavePhotos = _tasks.every(
        (t) => t['completed'] == true && t['photo'] != null,
      );
      if (completedTasks.length != _tasks.length || !allHavePhotos) {
        if (mounted) setState(() => _isLoading = false);
        Get.snackbar(
          'Incomplete Tasks',
          'Please complete all tasks and add a photo for each before signing out.',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
        return;
      }

      // ✅ IMPORTANT: Use indexed keys so multipart can carry all values
      for (var i = 0; i < completedTasks.length; i++) {
        request.fields['completed_tasks[$i]'] = completedTasks[i];
      }

      // (Optional but helpful for some backends)
      request.fields['completed_tasks_count'] =
          completedTasks.length.toString();

      // 📷 Attach photos for each completed task (keyed by task ID)
      for (final task in _tasks) {
        if (task['completed'] == true && task['photo'] != null) {
          final photoPath = (task['photo'] as XFile).path;
          final photoFile = await http.MultipartFile.fromPath(
            'task_photos[${task['id']}]',
            photoPath,
          );
          request.files.add(photoFile);
        }
      }

      // (Optional) Make sure job_id is present if your backend checks per job
      if (_jobData?['id'] != null) {
        request.fields['job_id'] = _jobData!['id'].toString();
      }

      // Debug
      print(
        '🧩 Tasks total: ${_tasks.length}, completed: ${completedTasks.length}',
      );
      print('🧩 Completed IDs: $completedTasks');

      print("📦 Sign-Out Multipart Payload:");
      request.fields.forEach((k, v) => print("    $k: $v"));

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 120),
      );
      final responseBody = await streamedResponse.stream
          .bytesToString()
          .timeout(const Duration(seconds: 60));

      print('🔵 Status: ${streamedResponse.statusCode}');
      print('🔵 Content-Type: ${streamedResponse.headers['content-type']}');
      print('🔵 Raw body: $responseBody');

      if (responseBody.trim().isEmpty)
        throw Exception('Empty response from server.');

      // Parse response body
      Map<String, dynamic> responseData;
      try {
        responseData = jsonDecode(responseBody);
      } catch (e) {
        throw Exception("Failed to parse JSON: $e");
      }

      // Handle 400 - Early/Late signout reasons required
      if (streamedResponse.statusCode == 400) {
        if (mounted) setState(() => _isLoading = false);

        final earlySignout = responseData['early_signout'] == true;
        final lateSignout = responseData['late_signout'] == true;
        final message =
            responseData['message'] ?? 'Additional information required';
        final scheduledTime = responseData['scheduled_signout'];

        print("⚠️ 400 Response: early=$earlySignout, late=$lateSignout");

        if (earlySignout) {
          // Show dialog to get early signout reason
          await _showEarlySignoutReasonDialog(scheduledTime);
        } else if (lateSignout) {
          // Show dialog to get late signout reason
          await _showLateSignoutReasonDialog(scheduledTime);
        } else {
          // Generic 400 error
          Get.snackbar(
            'Error',
            message,
            backgroundColor: Colors.orange,
            colorText: Colors.white,
          );
        }
        return; // Exit method, don't throw
      }

      // Handle 200 - Success
      if (streamedResponse.statusCode == 200) {
        if (responseData['success'] == true) {
          await authController.logout();
          print("✅ Sign-out success! Navigating...");
          Get.snackbar(
            'Success',
            'Signed out successfully!',
            backgroundColor: Colors.green,
            colorText: Colors.white,
            duration: const Duration(seconds: 2),
          );
          await Future.delayed(const Duration(milliseconds: 1500));
          Get.offAll(() => OnboardingScreen());
        } else {
          throw Exception(responseData['message'] ?? 'Sign out failed');
        }
      } else {
        // Other error codes
        final message =
            responseData['message'] ??
            'Server error: ${streamedResponse.statusCode}';
        throw Exception(message);
      }
    } catch (e) {
      _errorMessage = e.toString().replaceAll('Exception: ', '');
      print("❌ Error: $_errorMessage");
      if (mounted) setState(() => _isLoading = false);
      Get.snackbar(
        'Error',
        _errorMessage,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);

    return WillPopScope(
      onWillPop: () async {
        if (_showCamera) {
          setState(() => _showCamera = false);
          return false; // Prevent pop, just go to phone screen
        }
        return true; // Allow system pop
      },
      child: Scaffold(
        body:
            _showCamera
                ? _buildModernCameraScreen(size, theme)
                : _buildModernPhoneInputScreen(size, theme),
      ),
    );
  }

  Widget _buildModernPhoneInputScreen(Size size, ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            theme.colorScheme.primary.withOpacity(0.1),
            theme.colorScheme.surface,
          ],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Header
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.phone_android,
                      size: 48,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Employee Sign In/Out',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter your registered phone number',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Phone Input
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: size.width * 0.3,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedCountryCode,
                          isExpanded: true,
                          style: theme.textTheme.bodyMedium,
                          items:
                              _countryCodes.entries.map((entry) {
                                return DropdownMenuItem<String>(
                                  value: entry.value,
                                  child: Text('${entry.key} ${entry.value}'),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedCountryCode = value;
                            });
                          },
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          hintText: 'Phone number',
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Error Message
              if (_errorMessage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(
                    _errorMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),

              // Continue Button
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _verifyPhone,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child:
                      _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text(
                            'Continue',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                ),
              ),

              // Back Button below Continue
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () {
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    } else {
                      Get.back(); // fallback for GetX navigation
                    }
                  },
                  icon: Icon(
                    Icons.arrow_back,
                    color: theme.colorScheme.primary,
                  ),
                  label: Text(
                    'Back',
                    style: TextStyle(color: theme.colorScheme.primary),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: theme.colorScheme.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernCameraScreen(Size size, ThemeData theme) {
    return Stack(
      children: [
        // Camera Preview
        if (_isCameraReady && _cameraController != null)
          SizedBox(
            width: size.width,
            height: size.height,
            child: CameraPreview(_cameraController!),
          )
        else
          const Center(child: CircularProgressIndicator()),

        // App Bar
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => setState(() => _showCamera = false),
            ),
            title: Text(
              _isSigningOut ? 'Sign Out' : 'Sign In',
              style: const TextStyle(color: Colors.white),
            ),
            centerTitle: true,
          ),
        ),

        // User Info Card
        if (_userData != null)
          Positioned(
            top: kToolbarHeight + 16,
            left: 16,
            right: 16,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _userData!['name'],
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_jobData != null &&
                      _jobData!['work_order_number'] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Work Order: ${_jobData!['work_order_number']}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.amberAccent,
                        ),
                      ),
                    ),
                  if (_isSigningOut && _activeSession != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'Sign-in Time: ${_activeSession!['start_time']}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

        // Tasks List (if signing out)
        if (_isSigningOut && _tasks.isNotEmpty)
          Positioned(
            left: 12,
            right: 12,
            bottom: 100,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.black.withOpacity(0.85),
                    Colors.black.withOpacity(0.75),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.2),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with progress
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.15),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(20),
                        topRight: Radius.circular(20),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.assignment_turned_in,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tasks to Complete',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_tasks.where((t) => t['completed'] == true).length}/${_tasks.length} completed',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Progress indicator
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 50,
                              height: 50,
                              child: CircularProgressIndicator(
                                value:
                                    _tasks.isEmpty
                                        ? 0
                                        : _tasks
                                                .where(
                                                  (t) => t['completed'] == true,
                                                )
                                                .length /
                                            _tasks.length,
                                strokeWidth: 4,
                                backgroundColor: Colors.white.withOpacity(0.2),
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  _tasks.every((t) => t['completed'] == true)
                                      ? Colors.greenAccent
                                      : Colors.amberAccent,
                                ),
                              ),
                            ),
                            Text(
                              '${((_tasks.isEmpty ? 0 : _tasks.where((t) => t['completed'] == true).length / _tasks.length) * 100).toInt()}%',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Task list
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: _tasks.length,
                      itemBuilder: (context, index) {
                        final task = _tasks[index];
                        final isCompleted = task['completed'] == true;
                        final hasPhoto = task['photo'] != null;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color:
                                isCompleted
                                    ? Colors.green.withOpacity(0.15)
                                    : Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  isCompleted
                                      ? Colors.green.withOpacity(0.5)
                                      : Colors.white.withOpacity(0.2),
                              width: 1.5,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                // Status icon
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color:
                                        isCompleted
                                            ? Colors.green
                                            : Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color:
                                          isCompleted
                                              ? Colors.green
                                              : Colors.white.withOpacity(0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: Center(
                                    child:
                                        isCompleted
                                            ? const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 20,
                                            )
                                            : Text(
                                              '${index + 1}',
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Task description
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task['description'] ??
                                            'Task ${index + 1}',
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (isCompleted && hasPhoto)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4,
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.camera_alt,
                                                color: Colors.green[300],
                                                size: 14,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                'Photo added',
                                                style: TextStyle(
                                                  color: Colors.green[300],
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                // Status badge
                                if (isCompleted)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.green,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'Done',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.orange.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.orange,
                                        width: 1,
                                      ),
                                    ),
                                    child: const Text(
                                      'Pending',
                                      style: TextStyle(
                                        color: Colors.orange,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  // Footer hint
                  if (_tasks.any((t) => t['completed'] != true))
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.15),
                        borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: Colors.orange[300],
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Complete all tasks before signing out',
                              style: TextStyle(
                                color: Colors.orange[300],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

        // Capture Button
        Positioned(
          bottom: 32,
          left: 0,
          right: 0,
          child: Center(
            child: FloatingActionButton.large(
              backgroundColor: theme.colorScheme.primary,
              onPressed: _isLoading ? null : _captureSelfie,
              child:
                  _isLoading
                      ? CircularProgressIndicator(color: Colors.white)
                      : const Icon(Icons.camera_alt, size: 32),
            ),
          ),
        ),
      ],
    );
  }
}

class SignInSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic>? project;
  final String signInTime;

  SignInSuccessScreen({
    required this.user,
    this.project,
    required this.signInTime,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final themedata = Get.put(AttendanceThemecontroler());

    return Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: width / 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, size: height / 6, color: Colors.green),
              SizedBox(height: height / 20),
              Text(
                'Sign In Successful!'.tr,
                style: lmedium.copyWith(
                  fontSize: 24,
                  color:
                      themedata.isdark
                          ? AttendanceColor.white
                          : AttendanceColor.black,
                ),
              ),
              SizedBox(height: height / 40),
              Text(
                'Welcome ${user['name']}',
                style: lregular.copyWith(fontSize: 18),
              ),
              if (project != null) ...[
                SizedBox(height: height / 40),
                Text(
                  'Project: ${project!['name']}',
                  style: lregular.copyWith(fontSize: 16),
                ),
              ],
              SizedBox(height: height / 40),
              Text(
                'Sign-in Time: $signInTime',
                style: lregular.copyWith(fontSize: 16),
              ),
              SizedBox(height: height / 10),
              SizedBox(
                width: double.infinity,
                height: height / 14,
                child: ElevatedButton(
                  onPressed: () => Get.offAll(() => HRDashboard()),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AttendanceColor.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(
                    'Continue to Dashboard'.tr,
                    style: lmedium.copyWith(
                      fontSize: 16,
                      color: AttendanceColor.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SignOutSuccessScreen extends StatelessWidget {
  final Map<String, dynamic> user;
  final Map<String, dynamic>? project;
  final String signInTime;
  final String signOutTime;

  SignOutSuccessScreen({
    required this.user,
    this.project,
    required this.signInTime,
    required this.signOutTime,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;
    final themedata = Get.put(AttendanceThemecontroler());

    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: width / 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.check_circle, size: height / 6, color: Colors.green),
                SizedBox(height: height / 20),
                Text(
                  'Sign Out Successful!'.tr,
                  style: lmedium.copyWith(
                    fontSize: 24,
                    color:
                        themedata.isdark
                            ? AttendanceColor.white
                            : AttendanceColor.black,
                  ),
                ),
                SizedBox(height: height / 40),
                Text(
                  'Goodbye ${user['name']}',
                  style: lregular.copyWith(fontSize: 18),
                ),
                if (project != null) ...[
                  SizedBox(height: height / 40),
                  Text(
                    'Project: ${project!['name']}',
                    style: lregular.copyWith(fontSize: 16),
                  ),
                ],
                SizedBox(height: height / 40),
                Text(
                  'Sign-in Time: $signInTime',
                  style: lregular.copyWith(fontSize: 16),
                ),
                SizedBox(height: height / 40),
                Text(
                  'Sign-out Time: $signOutTime',
                  style: lregular.copyWith(fontSize: 16),
                ),
                SizedBox(height: height / 10),
                SizedBox(
                  width: double.infinity,
                  height: height / 14,
                  child: ElevatedButton(
                    onPressed: () => Get.offAll(() => OnboardingScreen()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AttendanceColor.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Return to Home'.tr,
                      style: lmedium.copyWith(
                        fontSize: 16,
                        color: AttendanceColor.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
