import 'package:employee/attendance_gloabelclass/attendance_prefsname.dart';
import 'package:employee/attendance_theme/attendance_theme.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AttendanceThemecontroler extends GetxController {
@override
void onInit() {
  SharedPreferences.getInstance().then((value) {
    // Use null-aware operator ?? to safely default to false
    isdark = value.getBool(attendanceDarkMode) ?? false;

    if (isdark) {
      Get.changeTheme(AttendanceMythemes.darkTheme);
    } else {
      Get.changeTheme(AttendanceMythemes.lightTheme);
    }

    update();
  });

  super.onInit();
}


  var isdark = false;

  Future<void> changeThem(state) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    isdark = prefs.getBool(attendanceDarkMode) ?? true;
    isdark = !isdark;

    prefs.setBool(attendanceDarkMode, isdark);

    if (state == true) {
      Get.changeTheme(AttendanceMythemes.darkTheme);
      isdark = true;
    } else {
      Get.changeTheme(AttendanceMythemes.lightTheme);
      isdark = false;
    }
    update();
  }
}
