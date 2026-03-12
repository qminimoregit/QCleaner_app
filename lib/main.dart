import 'dart:async';
import 'dart:io';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/controllers/notification_controller.dart';
import 'package:employee/models/notification_model.dart';
import 'package:employee/pages/attendance_dashboard.dart';
import 'package:employee/pages/onboarding_screen.dart';
import 'package:employee/pages/splash_screen.dart';
import 'package:employee/auth/login_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Firebase messaging background handler (must be top-level)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await setupNotificationChannels();
  
  // Initialize controllers in background context
  WidgetsFlutterBinding.ensureInitialized();
  final sharedPrefs = await SharedPreferences.getInstance();
  Get.put(sharedPrefs);
  Get.put(NotificationController());
  
  showFlutterNotification(message);
  Get.find<NotificationController>().addNotification(message);
}

Future<void> requestLocationPermission() async {
  LocationPermission permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
    permission = await Geolocator.requestPermission();
  }

  if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
    final position = await Geolocator.getCurrentPosition();
    print('User location: ${position.latitude}, ${position.longitude}');
  }
}

// Notification channels setup
Future<void> setupNotificationChannels() async {
  await AwesomeNotifications().initialize(
    null,
    [
      NotificationChannel(
        channelKey: 'shift_channel',
        channelName: 'Shift Notifications',
        channelDescription: 'Notifications for upcoming shifts',
        importance: NotificationImportance.High,
        defaultColor: Colors.blue,
        ledColor: Colors.blue,
        playSound: true,
      ),
      NotificationChannel(
        channelKey: 'break_channel',
        channelName: 'Break Reminders',
        channelDescription: 'Notifications for break times',
        importance: NotificationImportance.High,
        defaultColor: Colors.green,
        ledColor: Colors.green,
        playSound: true,
      ),
      NotificationChannel(
        channelKey: 'general_channel',
        channelName: 'General Notifications',
        channelDescription: 'General app notifications',
        importance: NotificationImportance.Default,
        defaultColor: Colors.grey,
        ledColor: Colors.grey,
      )
    ],
    debug: true,
  );
}

void showFlutterNotification(RemoteMessage message) {
  final channel = message.notification?.android?.channelId ?? 
                 message.data['channel'] ?? 
                 'general_channel';
  
  AwesomeNotifications().createNotification(
    content: NotificationContent(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      channelKey: channel,
      title: message.notification?.title ?? 'New Notification',
      body: message.notification?.body ?? '',
      payload: message.data.map((key, value) => MapEntry(key, value?.toString())),
      notificationLayout: NotificationLayout.Default,
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();
  await setupNotificationChannels();
  await requestLocationPermission();

  await AwesomeNotifications().isNotificationAllowed().then((isAllowed) async {
    if (!isAllowed) {
      await AwesomeNotifications().requestPermissionToSendNotifications();
    }
  });

  final sharedPrefs = await SharedPreferences.getInstance();
  Get.put(sharedPrefs);
  Get.put(AuthController());
  Get.put(NotificationController());

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const EmployeeAttendanceApp());
}

class EmployeeAttendanceApp extends StatelessWidget {
  const EmployeeAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Employee Attendance',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue[800]!,
          primary: Colors.blue[800],
          secondary: Colors.blue[600],
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.blue[800],
          foregroundColor: Colors.white,
          elevation: 4,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue[800],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16, 
            vertical: 14,
          ),
        ),
      ),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  final AuthController authController = Get.find<AuthController>();
  final NotificationController notificationController = Get.find<NotificationController>();
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  StreamSubscription<RemoteMessage>? _messageStream;

  @override
  void initState() {
    super.initState();
    _setupFirebaseMessaging();
  }

  @override
  void dispose() {
    _messageStream?.cancel();
    super.dispose();
  }

Future<void> _setupFirebaseMessaging() async {
  try {
    final firebaseApp = Firebase.app();
    debugPrint('✅ Firebase app initialized: ${firebaseApp.name}');

    final settings = await _firebaseMessaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );
    debugPrint('🔔 Notification permissions: ${settings.authorizationStatus}');

    // ✅ Skip APNs logic on Android
    if (Platform.isAndroid) {
      final String? fcmToken = await _firebaseMessaging.getToken();
      debugPrint('✅ Android FCM token: ${fcmToken?.substring(0, 10)}...');
      if (fcmToken != null && authController.isAuthenticated) {
        await _sendTokenToServer(fcmToken);
      }
      return;
    }

    // ✅ iOS APNs wait loop
    String? apnsToken;
    for (int i = 0; i < 5; i++) {
      apnsToken = await _firebaseMessaging.getAPNSToken();
      if (apnsToken != null) break;
      debugPrint('⏳ Waiting for APNs token...');
      await Future.delayed(const Duration(seconds: 1));
    }

    if (apnsToken == null) {
      debugPrint('❌ APNs token not available after retry');
      return;
    }

    debugPrint('✅ iOS APNs token: $apnsToken');

    final String? fcmToken = await _firebaseMessaging.getToken();
    if (fcmToken != null && authController.isAuthenticated) {
      await _sendTokenToServer(fcmToken);
    }

  } catch (e, stack) {
    debugPrint('❌ Firebase setup error: $e');
    debugPrint('📄 Stack trace: $stack');
  }
}



  Future<void> _sendTokenToServer(String token) async {
    try {
      await authController.updateFcmToken(token);
      debugPrint('✅ FCM token sent to server successfully');
    } catch (e) {
      debugPrint('❌ Error sending FCM token: $e');
      // Retry logic could be added here
    }
  }

  void _handleNotificationNavigation(RemoteMessage message) {
    final type = message.data['type'];
    switch (type) {
      case 'break_reminder':
        // Handle break notification
        break;
      case 'shift_alert':
        // Handle shift notification
        break;
      default:
        // Handle generic notification
        break;
    }
  }

@override
Widget build(BuildContext context) {
  return GetBuilder<AuthController>(
    builder: (authController) {
      if (!authController.initialized) {
        return const SplashScreen(); // Wait until session is loaded
      }

      // ✅ If user is authenticated, go directly to dashboard (skip onboarding)
      if (authController.isAuthenticated) {
        return const HRDashboard();
      }

      // ✅ If not authenticated, but hasn't seen onboarding — show it
      if (!authController.hasSeenOnboarding) {
        return OnboardingScreen();
      }

      // ✅ Fallback: not authenticated, but onboarding completed
      return const LoginScreen();
    },
  );
}
}