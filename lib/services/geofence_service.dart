import 'dart:async';
import 'dart:convert';
import 'dart:math' as Math;
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

import '../controllers/auth_controller.dart';
import '../utils/timezone_helper.dart';

class GeoFenceService extends GetxService {
  StreamSubscription<Position>? _sub;
  bool _signoutInFlight = false;
  DateTime? _outsideSince;

  // Configurable
  double radiusM = 200;          // geofence radius
  int exitDwellSeconds = 120;    // must be outside for this long

  // Session context
  int? _logId;
  double? _siteLat;
  double? _siteLng;

  bool get isRunning => _sub != null;

  double _distanceMeters(double lat1, double lon1, double lat2, double lon2) {
    const earth = 6371000.0;
    final dLat = (lat2 - lat1) * 3.141592653589793 / 180.0;
    final dLon = (lon2 - lon1) * 3.141592653589793 / 180.0;
    final a = (Maths.sin(dLat/2) * Maths.sin(dLat/2)) +
        (Maths.cos(lat1 * 3.141592653589793 / 180.0) *
         Maths.cos(lat2 * 3.141592653589793 / 180.0) *
         Maths.sin(dLon/2) * Maths.sin(dLon/2));
    final c = 2 * Maths.atan2(Maths.sqrt(a), Maths.sqrt(1 - a));
    return earth * c;
  }

  Future<void> start({
    required int logId,
    required double siteLat,
    required double siteLng,
    double? customRadiusM,
    int? customDwellSeconds,
  }) async {
    await stop(); // ensure clean

    _logId   = logId;
    _siteLat = siteLat;
    _siteLng = siteLng;

    if (customRadiusM != null) radiusM = customRadiusM;
    if (customDwellSeconds != null) exitDwellSeconds = customDwellSeconds;

    // Permissions (assumes you've requested earlier)
    final hasService = await Geolocator.isLocationServiceEnabled();
    if (!hasService) return;

    final settings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 25, // meters
    );

    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) => _handlePosition(pos),
      onError: (e) { /* optionally log */ },
      cancelOnError: false,
    );
  }

  Future<void> stop() async {
    await _sub?.cancel();
    _sub = null;
    _outsideSince = null;
    _signoutInFlight = false;
  }

  Future<void> _handlePosition(Position pos) async {
    if (_logId == null || _siteLat == null || _siteLng == null) return;

    final dist = Geolocator.distanceBetween(
      _siteLat!, _siteLng!, pos.latitude, pos.longitude,
    );

    final now = DateTime.now();

    if (dist > radiusM) {
      // first time outside
      _outsideSince ??= now;

      // dwell satisfied?
      final outSeconds = now.difference(_outsideSince!).inSeconds;
      if (!_signoutInFlight && outSeconds >= exitDwellSeconds) {
        _signoutInFlight = true;
        await _autoSignOut(pos);
      }
    } else {
      // back inside -> reset dwell
      _outsideSince = null;
    }
  }

  Future<void> _autoSignOut(Position pos) async {
    try {
      final auth = Get.find<AuthController>();
      final headers = await auth.getAuthHeaders(); // if your endpoint requires auth
      headers['Content-Type'] = 'application/json';
      headers['App-Timezone'] = await getDeviceTimezone();

      final body = {
        'log_id': _logId,
        'latitude':  pos.latitude,
        'longitude': pos.longitude,
      };

      final uri = Uri.parse('https://clean.qldqualityclean.com.au/api/api/auto-signout');
      final res = await http.post(uri, headers: headers, body: jsonEncode(body)).timeout(const Duration(seconds: 30));
      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        // optional: show local notification if you use Awesome Notifications
        // AwesomeNotifications().createNotification(...)

        await stop();
        // Navigate safely to onboarding/login
        auth.logout(); // ensure token/session cleared if needed
      } else {
        _signoutInFlight = false; // allow retry
      }
    } catch (_) {
      _signoutInFlight = false; // allow retry
    }
  }
}

// tiny math helpers without extra imports
class Maths {
  static double sin(double v) => Math.sin(v);
  static double cos(double v) => Math.cos(v);
  static double sqrt(double v) => Math.sqrt(v);
  static double atan2(double y, double x) => Math.atan2(y, x);
}
