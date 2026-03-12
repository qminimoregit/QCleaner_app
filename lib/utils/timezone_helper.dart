import 'package:flutter_timezone/flutter_timezone.dart';

Future<String> getDeviceTimezone() async {
  return await FlutterTimezone.getLocalTimezone();
}
