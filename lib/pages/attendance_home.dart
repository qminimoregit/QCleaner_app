import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_gloabelclass/attendance_icons.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/auth/login_screen.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/controllers/notification_controller.dart';
import 'package:employee/models/notification_model.dart';
import 'package:employee/pages/job_detail_screen.dart';
import 'package:employee/pages/jobtype_selection_screen.dart';
import 'package:employee/pages/product_request_screen.dart';
import 'package:employee/utils/timezone_helper.dart';
import 'package:employee/widgets/job_request_countdown.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:shimmer/shimmer.dart';

class AttendanceHome extends StatefulWidget {
  const AttendanceHome({super.key});
  @override
  State<AttendanceHome> createState() => _AttendanceHomeState();
}

class AssignedTask {
  final int id;
  final int employeeLogId;
  final int projectId;
  final String assignedBy;
  final String description;
  final bool completed;
  final String? completionPhotoPath;

  AssignedTask({
    required this.id,
    required this.employeeLogId,
    required this.projectId,
    required this.assignedBy,
    required this.description,
    required this.completed,
    this.completionPhotoPath,
  });

factory AssignedTask.fromJson(Map<String, dynamic> json) {
  int parseInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  return AssignedTask(
    id: parseInt(json['id']),
    employeeLogId: parseInt(json['employee_log_id']),
    projectId: parseInt(json['project_id']),
    assignedBy: json['assigned_by'] ?? 'Unknown',
    description: json['task_description'] ?? 'No description',
    completed: json['completed'] == 1 || json['completed'] == true || json['completed'] == '1',
    completionPhotoPath: json['completion_photo_path'],
  );
}

}

class _AttendanceHomeState extends State<AttendanceHome> {
  final themedata = Get.put(AttendanceThemecontroler());
  final authController = Get.find<AuthController>();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;

  String userName = "Loading...";
  int workingDays = 0;
  int projectId = 0;
  String currentMonth = "";
  String weeklyHours = "00:00";
  List<AssignedTask> assignedTasks = [];
  List<Map<String, dynamic>> userJobs = []; 
  bool isLoading = true;
  File? _profileImage;
  String? _profileImageUrl;
  StreamSubscription<RemoteMessage>? _messageStream;

  String signInTime = "--:--";
  String signOutTime = "--:--";

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _loadProfileImage();
    _initNotifications();
  }

  @override
  void dispose() {
    _messageStream?.cancel();
    super.dispose();
  }

  void _initNotifications() async {
    await AwesomeNotifications().initialize(
      null,
      [
        NotificationChannel(
          channelKey: 'break_channel',
          channelName: 'Break Reminders',
          channelDescription: 'Notifications for break times',
          importance: NotificationImportance.High,
          defaultColor: Colors.green,
          ledColor: Colors.green,
        )
      ],
      debug: true,
    );

    await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    String? token = await _firebaseMessaging.getToken();
    if (token != null && authController.isAuthenticated) {
      await _sendTokenToServer(token);
    }
    _messageStream = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _showNotification(message);
    });
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        _handleNotification(message);
      }
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotification);
  }

  Future<void> _sendTokenToServer(String token) async {
    try {
      final response = await http.post(
        Uri.parse('https://clean.qldqualityclean.com.au/api/fcm-token'),
        headers: {
          'Authorization': 'Bearer ${authController.token}',
          'Content-Type': 'application/json',
        },
        body: json.encode({'token': token}),
      );
      print('FCM Token uploaded: ${response.statusCode}');
    } catch (e) {
      print('Error uploading FCM token: $e');
    }
  }

  void _showNotification(RemoteMessage message) {
    AwesomeNotifications().createNotification(
      content: NotificationContent(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        channelKey: 'break_channel',
        title: message.notification?.title ?? 'Break Reminder',
        body: message.notification?.body ?? '',
        payload: {'type': message.data['type'] ?? 'break_reminder'},
      ),
    );
  }

  void _handleNotification(RemoteMessage message) {
    if (message.data['type'] == 'break_reminder') {
      Get.snackbar(
        message.notification?.title ?? 'Break Time',
        message.notification?.body ?? 'Time for your break!',
        backgroundColor: themedata.isdark
            ? AttendanceColor.lightblack
            : AttendanceColor.white,
      );
    }
  }

  void safeSetState(VoidCallback fn) {
    if (mounted) setState(fn);
  }

// In your _loadUserData() method, replace the tasks processing section with this:

// Replace your existing task processing section in _loadUserData() with this:

// Replace your existing _loadUserData() method with this updated version:

Future<void> _loadUserData() async {
  print("[DEBUG] Starting _loadUserData");
  print("[DEBUG] Authenticated: ${authController.isAuthenticated}");
  print("[DEBUG] Token: ${authController.token}");

  if (!authController.isAuthenticated || authController.token == null) {
    print("[DEBUG] Not authenticated. Exiting...");
    safeSetState(() {
      isLoading = false;
    });
    Get.offAll(() => const LoginScreen());
    return;
  }

  safeSetState(() {
    isLoading = true;
  });

  final timezone = await getDeviceTimezone();

  try {
    final response = await http.get(
      Uri.parse('https://clean.qldqualityclean.com.au/api/employee/dashboard'),
      headers: {
        'Authorization': 'Bearer ${authController.token}',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'App-Timezone': timezone,
      },
    );

    print("[DEBUG] Response Code: ${response.statusCode}");
    print("[DEBUG] Full API Response: ${response.body}");

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      print("[DEBUG] Parsed JSON: $data");

      if (data['success'] == true) {
        final user = data['user'];
        final attendanceLogs = data['attendance'];
        
        List<AssignedTask> loadedTasks = [];
        if (data['todays_tasks'] != null && data['todays_tasks'] is List) {
          loadedTasks = (data['todays_tasks'] as List)
              .map((taskJson) => AssignedTask.fromJson(taskJson))
              .toList();
          print("[DEBUG] Loaded ${loadedTasks.length} tasks from 'todays_tasks'.");
        }
        

        /// --- Parse ALL assigned jobs ---
        userJobs = [];
        if (data['assigned_jobs'] != null && data['assigned_jobs'] is List) {
          userJobs = List<Map<String, dynamic>>.from(data['assigned_jobs']);
          print("[DEBUG] assigned_jobs loaded: ${userJobs.length} jobs");
        } else if (data['job'] != null && data['job'] is Map) {
          // fallback if only one job (old style)
          userJobs = [data['job']];
          print("[DEBUG] single job loaded via fallback");
        } else {
          print("[DEBUG] No assigned_jobs or job in API response");
        }

        // Print each job for debugging
        for (var job in userJobs) {
          print("[DEBUG] JOB: ${jsonEncode(job)}");
        }

        // FIXED: Get current active session sign in/out times
        String currentSignIn = "--:--";
        String currentSignOut = "--:--";

        // First, check if there's an active session in the API response
        if (data['active_session'] != null && data['active_session'] is Map) {
          print("[DEBUG] Found active_session in API response");
          final activeSession = data['active_session'];
          
          currentSignIn = _formatTime(activeSession['start_time']);
          currentSignOut = activeSession['end_time'] != null
              ? _formatTime(activeSession['end_time'])
              : "--:--";
              
          print("[DEBUG] Active session - Sign In: $currentSignIn, Sign Out: $currentSignOut");
        } 
        // If no active session in API, look for the most recent attendance log without end_time
        else if (attendanceLogs is List && attendanceLogs.isNotEmpty) {
          print("[DEBUG] Looking for active session in attendance logs");
          
          // Sort by ID descending to get most recent first
          attendanceLogs.sort((a, b) {
            final idA = a['id'] ?? 0;
            final idB = b['id'] ?? 0;
            return idB.compareTo(idA);
          });

          // Look for the most recent log without end_time (active session)
          Map<String, dynamic>? activeLog;
          for (var log in attendanceLogs) {
            if (log['end_time'] == null || log['end_time'] == '') {
              activeLog = log;
              break;
            }
          }

          if (activeLog != null) {
            print("[DEBUG] Found active attendance log: ${activeLog['id']}");
            currentSignIn = _formatTime(activeLog['start_time']);
            currentSignOut = "--:--"; // Still working
          } else {
            // No active session, show the most recent completed session
            print("[DEBUG] No active session, showing most recent completed session");
            final latestLog = attendanceLogs.first;
            currentSignIn = _formatTime(latestLog['start_time']);
            currentSignOut = latestLog['end_time'] != null
                ? _formatTime(latestLog['end_time'])
                : "--:--";
          }
        }

        print("[DEBUG] Final Sign In: $currentSignIn, Sign Out: $currentSignOut");
        print("[DEBUG] Total unique tasks loaded: ${loadedTasks.length}");

        
        safeSetState(() {
          userName = user['name'] ?? "User";
          workingDays = data['working_days'] ?? 0;
          currentMonth = data['current_month'] ?? "";
          weeklyHours = data['weekly_hours']?.toString() ?? "00:00";
          signInTime = currentSignIn;
          signOutTime = currentSignOut;
          assignedTasks = loadedTasks; // Now contains only unique tasks
          isLoading = false;
        });
      } else {
        print("[DEBUG] API success == false");
        safeSetState(() => isLoading = false);
      }
    } else {
      print("[DEBUG] Failed HTTP call");
      safeSetState(() => isLoading = false);
    }
  } catch (e, stack) {
    print('[ERROR] Exception in _loadUserData: $e');
    print('[ERROR] StackTrace: $stack');
    safeSetState(() => isLoading = false);
  }
}

  Future<void> _loadProfileImage() async {
    try {
      final token = authController.token;
      if (token == null || token.isEmpty) return;

      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/contractor-profile'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final profile = data['profile'];
        if (data['success'] == true && profile != null && profile['profile_picture'] != null) {
          setState(() {
            _profileImageUrl = profile['profile_picture'];
          });
        }
      }
    } catch (e) {
      debugPrint('Error fetching profile picture: $e');
    }
  }

  String _formatTime(String? time) {
    if (time == null || time.isEmpty) return "--:--";
    try {
      if (time.split(':').length == 3) {
        return DateFormat('hh:mm a').format(DateFormat('HH:mm:ss').parse(time));
      } else {
        return DateFormat('hh:mm a').format(DateFormat('HH:mm').parse(time));
      }
    } catch (e) {
      print('[ERROR] Time format error: $e');
      return time;
    }
  }

  String _formatDate(String date) {
    try {
      return DateFormat('MMMM dd, yyyy').format(DateFormat('yyyy-MM-dd').parse(date));
    } catch (e) {
      return date;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    final attendanceCards = [
      AttendanceCard(
        icon: AttendancePngimage.checkin,
        title: "Sign In",
        value: signInTime,
      ),
      AttendanceCard(
        icon: AttendancePngimage.checkout,
        title: "Sign Out",
        value: signOutTime,
      ),
      AttendanceCard(
        icon: AttendancePngimage.calendar,
        title: "Total Days",
        value: workingDays.toString(),
      ),
      AttendanceCard(
        icon: AttendancePngimage.clock,
        title: "Weekly Hours",
        value: weeklyHours,
      ),
    ];

    return Scaffold(
      backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        toolbarHeight: height / 10,
        leadingWidth: width,
        surfaceTintColor: Colors.transparent,
        backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.white,
        elevation: 0,
        leading: Padding(
          padding: EdgeInsets.symmetric(horizontal: width / 20, vertical: height / 56),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AttendanceColor.primary.withOpacity(0.2),
                  ),
                ),
                child: CircleAvatar(
                  radius: 24,
                  backgroundColor: themedata.isdark ? Colors.grey[800] : Colors.grey[200],
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                          ? NetworkImage(_profileImageUrl!)
                          : null,
                  child: _profileImage == null && (_profileImageUrl == null || _profileImageUrl!.isEmpty)
                      ? Icon(Icons.person, color: Colors.grey[500])
                      : null,
                ),
              ),
              SizedBox(width: width / 26),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      userName, 
                      style: lbold.copyWith(
                        fontSize: 18,
                        color: themedata.isdark ? Colors.white : Colors.black
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              _buildNotificationIcon(),
              IconButton(
  icon: Icon(Icons.power_settings_new, size: 24),
  color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
  onPressed: () {
    Get.defaultDialog(
      title: "Logout Confirmation",
      middleText: "Are you sure you want to logout from QCLeaner?",
      textCancel: "No",
      textConfirm: "Yes",
      confirmTextColor: Colors.white,
      onConfirm: () async {
        await authController.logout();
        Get.offAll(() => const LoginScreen());
      },
      onCancel: () {
        Get.back();
      },
    );
  },
),

            ],
          ),
        ),
      ),
      body: isLoading
          ? _buildShimmerLoading()
          : RefreshIndicator(
              onRefresh: _loadUserData,
              color: AttendanceColor.primary,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.symmetric(horizontal: width / 20, vertical: height / 56),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with action buttons
Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  children: [
    Flexible(
      child: Text(
        "My Dashboard", 
        style: lsemiBold.copyWith(
          fontSize: 22,
          color: themedata.isdark ? Colors.white : Colors.black
        ),
        overflow: TextOverflow.ellipsis,
      ),
    ),
    SizedBox(width: 8),
    Flexible(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.end,
        children: [
          _buildActionButton(
            icon: Icons.work_outline,
            label: "All Jobs",
            onPressed: () => Get.to(() =>  JobTypeSelectionScreen()),
            color: AttendanceColor.primary,
          ),
          _buildActionButton(
            icon: Icons.add,
            label: "Request",
            onPressed: () => Get.to(() => ProductRequestScreen()),
          ),
        ],
      ),
    ),
  ],
),
                    SizedBox(height: height / 30),

                    // --- JOB CARDS: Show all assigned jobs ---
                    if (userJobs.isNotEmpty) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Current Jobs", 
                            style: lsemiBold.copyWith(
                              fontSize: 18,
                              color: themedata.isdark ? Colors.white : Colors.black
                            ),
                          ),
                          TextButton(
                            onPressed: () {},
                            child: Text(
                              "View All",
                              style: lregular.copyWith(
                                color: AttendanceColor.primary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      ...userJobs.map((job) => _buildJobCard(job, width)).toList(),
                      SizedBox(height: 20),
                    ],

                    // Attendance Summary Cards
                    Text(
                      "Attendance Summary", 
                      style: lsemiBold.copyWith(
                        fontSize: 18,
                        color: themedata.isdark ? Colors.white : Colors.black
                      ),
                    ),
SizedBox(
  height: 320, // Or calculate dynamically as above
  child: GridView.builder(
    itemCount: attendanceCards.length,
    shrinkWrap: true,
    physics: NeverScrollableScrollPhysics(),
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: (width / 2 - 24) / 150,
    ),
    itemBuilder: (context, index) {
      final card = attendanceCards[index];
      return _buildAttendanceCard(card);
    },
  ),
),

                    SizedBox(height: 24),

                    // Tasks Section
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Assigned Tasks", 
                          style: lsemiBold.copyWith(
                            fontSize: 18,
                            color: themedata.isdark ? Colors.white : Colors.black
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: themedata.isdark ? Colors.grey[800] : Colors.grey[200],
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            "${assignedTasks.length} Tasks", 
                            style: lregular.copyWith(
                              fontSize: 12,
                              color: themedata.isdark ? Colors.white : Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 16),
                    assignedTasks.isEmpty
                        ? _buildEmptyTasksPlaceholder()
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: assignedTasks.length,
                            itemBuilder: (context, index) {
                              final task = assignedTasks[index];
                              return _buildTaskCard(task);
                            },
                            separatorBuilder: (context, index) => SizedBox(height: 12),
                          ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AttendanceColor.primary,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        onPressed: () {
          Get.to(() => ProductRequestScreen());
        },
        child: Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Shimmer.fromColors(
      baseColor: themedata.isdark ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: themedata.isdark ? Colors.grey[700]! : Colors.grey[100]!,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Profile placeholder
            Row(
              children: [
                CircleAvatar(radius: 25, backgroundColor: Colors.grey),
                SizedBox(width: 15),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(width: 150, height: 20, color: Colors.grey),
                    SizedBox(height: 5),
                    Container(width: 100, height: 15, color: Colors.grey),
                  ],
                ),
              ],
            ),
            SizedBox(height: 30),
            
            // Buttons placeholder
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Container(width: 80, height: 30, color: Colors.grey),
                SizedBox(width: 10),
                Container(width: 80, height: 30, color: Colors.grey),
              ],
            ),
            SizedBox(height: 30),
            
            // Jobs placeholder
            Container(width: 150, height: 20, color: Colors.grey),
            SizedBox(height: 15),
            Container(
              width: double.infinity,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey,
              ),
            ),
            SizedBox(height: 30),
            
            // Attendance cards placeholder
            Container(width: 150, height: 20, color: Colors.grey),
            SizedBox(height: 15),
            GridView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.2,
              ),
              itemCount: 4,
              itemBuilder: (context, index) => Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey,
                ),
              ),
            ),
            SizedBox(height: 30),
            
            // Tasks placeholder
            Container(width: 150, height: 20, color: Colors.grey),
            SizedBox(height: 15),
            ListView.builder(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              itemCount: 3,
              itemBuilder: (context, index) => Container(
                margin: EdgeInsets.only(bottom: 12),
                height: 80,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

Widget _buildActionButton({
  required IconData icon,
  required String label,
  required VoidCallback onPressed,
  Color? color,
}) {
  return ConstrainedBox(
    constraints: BoxConstraints(
      minWidth: 80, // Minimum width you want
      maxWidth: 120, // Maximum width you want
    ),
    child: ElevatedButton.icon(
      icon: Icon(icon, size: 18),
      label: Text(label, overflow: TextOverflow.ellipsis),
      style: ElevatedButton.styleFrom(
        backgroundColor: color ?? AttendanceColor.teal,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        elevation: 0,
      ),
      onPressed: onPressed,
    ),
  );
}

String _formatDuration(Duration duration) {
  final h = duration.inHours;
  final m = duration.inMinutes % 60;
  final s = duration.inSeconds % 60;
  return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
}

String _formatAllocatedDuration(dynamic input) {
  int totalMinutes = 0;

  // Case 1: String in "HH:mm"
  if (input is String && input.contains(":")) {
    try {
      final parts = input.split(":");
      final hours = int.tryParse(parts[0]) ?? 0;
      final minutes = int.tryParse(parts[1]) ?? 0;
      totalMinutes = hours * 60 + minutes;
    } catch (e) {
      print("[ERROR] Failed to parse HH:mm: $e");
      return "Invalid";
    }
  }
  // Case 2: Decimal format (e.g., 0.5)
  else if (input is double || input is int) {
    try {
      final value = input is int ? input.toDouble() : input;
      totalMinutes = (value * 60).round();
    } catch (e) {
      print("[ERROR] Failed to parse double: $e");
      return "Invalid";
    }
  }

  // Convert minutes to hr/min format
  final hours = totalMinutes ~/ 60;
  final minutes = totalMinutes % 60;

  String result = "";
  if (hours > 0) result += "$hours hr${hours > 1 ? 's' : ''}";
  if (minutes > 0) result += (result.isNotEmpty ? " " : "") + "$minutes min";

  return result.isNotEmpty ? result : "0 min";
}

Duration _convertToDuration(dynamic input) {
  if (input == null) return Duration.zero;

  // Case 1: String format "HH:mm"
  if (input is String && input.contains(':')) {
    try {
      final parts = input.split(':');
      final hours = int.tryParse(parts[0]) ?? 0;
      final minutes = int.tryParse(parts[1]) ?? 0;
      return Duration(hours: hours, minutes: minutes);
    } catch (e) {
      print("[ERROR] Failed to parse HH:mm: $e");
      return Duration.zero;
    }
  }

  // Case 2: Decimal or int (e.g., 0.5 hours)
  if (input is int || input is double) {
    final value = (input is int) ? input.toDouble() : input;
    return Duration(minutes: (value * 60).round());
  }

  return Duration.zero;
}



Widget _buildJobCard(Map<String, dynamic> job, double width) {
  print("[JOB CARD DEBUG] Full Job Data: ${jsonEncode(job)}");

  final jobType = job['type']?.toString().toLowerCase() ?? 'adhoc';
  IconData jobIcon;
  Color iconColor;
  String jobTypeText;

  switch (jobType) {
    case 'adhoc':
      jobIcon = Icons.flash_on;
      iconColor = Colors.orange;
      jobTypeText = 'ADHOC';
      break;
    case 'periodic':
      jobIcon = Icons.repeat;
      iconColor = Colors.blue;
      jobTypeText = 'PERIODIC';
      break;
    case 'jobrequest':
      jobIcon = Icons.work_history;
      iconColor = Colors.teal;
      jobTypeText = 'JOB REQUEST';
      break;
    default:
      jobIcon = Icons.work_outline;
      iconColor = Colors.green;
      jobTypeText = 'JOB';
  }

  DateTime? _parseDateTime(String? dt) {
    if (dt == null || dt.isEmpty || dt == 'null') return null;
    try {
      return DateTime.parse(dt).toLocal();
    } catch (_) {
      try {
        return DateFormat("yyyy-MM-dd HH:mm:ss").parse(dt, true).toLocal();
      } catch (e) {
        print('[DEBUG] Could not parse datetime: $dt');
        return null;
      }
    }
  }

  Duration _parseAllocatedDuration(dynamic input) {
    int totalMinutes = 0;

    if (input is String && input.contains(":")) {
      try {
        final parts = input.split(":");
        final hours = int.tryParse(parts[0]) ?? 0;
        final minutes = int.tryParse(parts[1]) ?? 0;
        totalMinutes = hours * 60 + minutes;
      } catch (e) {
        print("[ERROR] Failed to parse HH:mm: $e");
      }
    } else if (input is double || input is int) {
      try {
        final value = input is int ? input.toDouble() : input;
        totalMinutes = (value * 60).round();
      } catch (e) {
        print("[ERROR] Failed to parse decimal: $e");
      }
    }

    return Duration(minutes: totalMinutes);
  }

  final startTime = _parseDateTime(job['preferred_date_time']?.toString());
  final endTime = _parseDateTime(job['end_date_time']?.toString());

  Widget? stopwatchBlock;

  if ((jobType == 'jobrequest' || jobType == 'periodic')) {
    final allocatedDuration = _parseAllocatedDuration(job['allocated_hours'] ?? job['hours']);
    DateTime? sessionStart;
    bool isSignedIn = false;

    if (job['active_session'] != null && job['active_session'] is Map) {
      sessionStart = _parseDateTime(job['active_session']['start_time']);
      if (sessionStart != null) {
        isSignedIn = true;
      }
    }

    stopwatchBlock = Container(
      margin: EdgeInsets.only(top: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.teal.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.teal.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.access_time, size: 18, color: Colors.teal),
          ),
          SizedBox(width: 12),
          Expanded(
            child: isSignedIn && sessionStart != null
                ? JobRequestCountdown(
  allocatedDuration: _convertToDuration(job['allocated_hours']),
  sessionStart: sessionStart,
  isSignedIn: isSignedIn,
  textStyle: TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.bold,
    color: Colors.teal[800],
  ),
)

                : Text(
                    "Allocated: ${_formatAllocatedDuration(job['allocated_hours'])}",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal[800],
                    ),
                  ),
          ),
        ],
      ),
    );
  } else if (startTime != null && endTime != null) {
    final duration = endTime.difference(startTime);
    stopwatchBlock = Container(
      margin: EdgeInsets.only(top: 16),
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.deepOrange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.deepOrange.withOpacity(0.3), width: 1),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.deepOrange.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.timer_off, size: 18, color: Colors.deepOrange),
          ),
          SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Total Duration",
                  style: lregular.copyWith(fontSize: 12, color: Colors.deepOrange[700])),
              SizedBox(height: 2),
              Text(
                _formatDuration(duration),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepOrange[800]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  return Card(
    margin: EdgeInsets.only(bottom: 12),
    elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    color: themedata.isdark ? Colors.grey[800] : Colors.white,
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        print('[DEBUG] Tapped job: ${job['id']}, type: $jobType');
        Get.to(() => JobDetailScreen(
              jobType: jobType,
              job: job,
              onActionDone: _loadUserData,
            ));
      },
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(jobIcon, color: iconColor, size: 28),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        jobTypeText,
                        style: lbold.copyWith(fontSize: 16, color: iconColor),
                      ),
                      if (job['location'] != null && job['location'].toString().isNotEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Row(
                            children: [
                              Icon(Icons.location_on,
                                  size: 16,
                                  color: themedata.isdark ? Colors.grey[400] : Colors.grey[600]),
                              SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  job['location'],
                                  style: lregular.copyWith(
                                    fontSize: 13,
                                    color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right,
                    color: themedata.isdark ? Colors.grey[400] : Colors.grey[600]),
              ],
            ),
            if (stopwatchBlock != null) stopwatchBlock,
          ],
        ),
      ),
    ),
  );
}


  Widget _buildAttendanceCard(AttendanceCard card) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: themedata.isdark ? Colors.grey[800] : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: AttendanceColor.lightprimary.withOpacity(0.2),
            ),
            child: Center(
              child: Image.asset(
                card.icon, 
                height: 20, 
                color: AttendanceColor.primary,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                card.title, 
                style: lregular.copyWith(
                  fontSize: 14,
                  color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              SizedBox(height: 4),
              Text(
                card.value, 
                style: lbold.copyWith(
                  fontSize: 20,
                  color: themedata.isdark ? Colors.white : Colors.black,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyTasksPlaceholder() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: themedata.isdark ? Colors.grey[800] : Colors.white,
      ),
      child: Column(
        children: [
          Icon(
            Icons.task_outlined,
            size: 60,
            color: themedata.isdark ? Colors.grey[600] : Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            "No tasks assigned", 
            style: lregular.copyWith(
              fontSize: 16,
              color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          SizedBox(height: 8),
          Text(
            "You'll see your assigned tasks here",
            style: lregular.copyWith(
              fontSize: 14,
              color: themedata.isdark ? Colors.grey[500] : Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildTaskCard(AssignedTask task) {
    final statusColor = task.completed ? AttendanceColor.green : AttendanceColor.orange;
    final statusBgColor = task.completed 
        ? AttendanceColor.lightgreen 
        : AttendanceColor.lightorange;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: themedata.isdark ? Colors.grey[800] : Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            // Status indicator
            Container(
              width: 4,
              height: 60,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: statusColor,
              ),
            ),
            SizedBox(width: 12),
            // Task icon
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: statusBgColor.withOpacity(0.2),
              ),
              child: Center(
                child: Icon(
                  task.completed ? Icons.check_circle_outline : Icons.access_time,
                  color: statusColor,
                  size: 24,
                ),
              ),
            ),
            SizedBox(width: 16),
            // Task details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.description,
                    style: lsemiBold.copyWith(
                      fontSize: 15,
                      color: themedata.isdark ? Colors.white : Colors.black,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 6),
                  Text(
                    "Assigned by Admin",
                    style: lregular.copyWith(
                      fontSize: 12,
                      color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            // Completion status
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusBgColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    task.completed ? "Completed" : "Pending",
                    style: lregular.copyWith(
                      fontSize: 12,
                      color: statusColor,
                    ),
                  ),
                ),
                if (task.completionPhotoPath != null)
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Icon(
                      Icons.photo_camera,
                      size: 18,
                      color: AttendanceColor.primary,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationIcon() {
    return GetBuilder<NotificationController>(
      builder: (controller) {
        return Stack(
          alignment: Alignment.topRight,
          children: [
            IconButton(
              icon: Icon(Icons.notifications_outlined,
                  color: themedata.isdark ? Colors.grey[400] : Colors.grey[600]),
              onPressed: _showNotificationsDialog,
            ),
            if (controller.unreadCount > 0)
              Positioned(
                right: 10,
                top: 10,
                child: Container(
                  padding: EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Center(
                    child: Text(
                      controller.unreadCount.toString(),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  void _showNotificationsDialog() {
    final controller = Get.find<NotificationController>();

    Get.dialog(
      Dialog(
        backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    'Notifications', 
                    style: lsemiBold.copyWith(
                      fontSize: 18,
                      color: themedata.isdark ? Colors.white : Colors.black,
                    ),
                  ),
                  Spacer(),
                  TextButton(
                    onPressed: () {
                      controller.markAllAsRead();
                      Get.back();
                    },
                    child: Text(
                      'Mark all read',
                      style: lregular.copyWith(
                        color: AttendanceColor.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: themedata.isdark ? Colors.grey[800] : Colors.grey[200]),
            Container(
              constraints: BoxConstraints(maxHeight: MediaQuery.of(Get.context!).size.height * 0.6),
              width: double.infinity,
              child: GetBuilder<NotificationController>(
                builder: (controller) {
                  return _buildNotificationList(controller);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationList(NotificationController controller) {
    if (controller.notifications.isEmpty) {
      return Padding(
        padding: EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none,
              size: 60,
              color: themedata.isdark ? Colors.grey[600] : Colors.grey[400],
            ),
            SizedBox(height: 16),
            Text(
              'No notifications',
              style: lregular.copyWith(
                fontSize: 16,
                color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      itemCount: controller.notifications.length,
      itemBuilder: (context, index) {
        final notification = controller.notifications[index];
        return _buildNotificationItem(notification);
      },
    );
  }

  Widget _buildNotificationItem(AppNotification notification) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          Get.find<NotificationController>().markAsRead(notification.id);
          _handleNotificationTap(notification);
        },
        child: Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: !notification.isRead
                ? (themedata.isdark 
                    ? Colors.blue[900]!.withOpacity(0.2) 
                    : Colors.blue[50])
                : Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: themedata.isdark ? Colors.grey[800]! : Colors.grey[200]!,
                width: 1,
              ),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: themedata.isdark ? Colors.grey[800] : Colors.grey[200],
                ),
                child: Icon(
                  Icons.notifications,
                  size: 20,
                  color: AttendanceColor.primary,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification.title,
                      style: lsemiBold.copyWith(
                        fontSize: 14,
                        color: themedata.isdark ? Colors.white : Colors.black,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: lregular.copyWith(
                        fontSize: 13,
                        color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                DateFormat('HH:mm').format(notification.timestamp),
                style: lregular.copyWith(
                  fontSize: 12,
                  color: themedata.isdark ? Colors.grey[500] : Colors.grey[500],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleNotificationTap(AppNotification notification) {
    Get.back(); // Close dialog
    final type = notification.payload?['type'];

    switch (type) {
      case 'break_reminder':
        Get.snackbar(
          notification.title, 
          notification.body,
          backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.white,
          colorText: themedata.isdark ? Colors.white : Colors.black,
        );
        break;
      case 'task_assigned':
        // Navigate to task details
        break;
      default:
        // Handle generic notification
        break;
    }
  }
}

class AttendanceCard {
  final String icon;
  final String title;
  final String value;

  AttendanceCard({
    required this.icon,
    required this.title,
    required this.value,
  });
}

class JobStopwatch extends StatefulWidget {
  final DateTime startTime;
  final DateTime? endTime;
  final TextStyle? textStyle;

  const JobStopwatch({
    Key? key,
    required this.startTime,
    this.endTime,
    this.textStyle,
  }) : super(key: key);

  @override
  State<JobStopwatch> createState() => _JobStopwatchState();
}

class _JobStopwatchState extends State<JobStopwatch> {
  Timer? _timer;
  late String _display;
  @override
  void initState() {
    super.initState();
    _display = _calc();
    // Only start timer for ongoing jobs (no end time)
    if (widget.endTime == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        setState(() {
          _display = _calc();
        });
      });
    }
  }

  String _format(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}";
  }

  String _calc() {
    final now = DateTime.now();
    final start = widget.startTime;
    final end = widget.endTime;

    if (end == null) {
      // Ongoing job - show elapsed time
      return _format(now.difference(start));
    } else {
      // Completed job - show total duration
      return _format(end.difference(start));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _display,
      style: widget.textStyle ??
          TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.deepOrange[800]),
    );
  }
}