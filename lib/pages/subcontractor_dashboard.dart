import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_gloabelclass/attendance_icons.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/pages/attendance_home.dart';
import 'package:employee/pages/attendance_note.dart';
import 'package:employee/pages/attendance_profile.dart';
import 'package:employee/pages/jobtype_selection_screen.dart';
import 'package:employee/pages/shift_dashboard_screen.dart';
import 'package:employee/pages/working_hours_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';



// Main Dashboard Widget
class SubcontractorDashboard extends StatefulWidget {
  final int initialTab;
  const SubcontractorDashboard({Key? key, this.initialTab = 0}) : super(key: key);

  @override
  State<SubcontractorDashboard> createState() => _SubcontractorDashboard();
}

class _SubcontractorDashboard extends State<SubcontractorDashboard> {
  late int _currentIndex;
  final PageController _pageController = PageController();
  final _themeController = Get.put(AttendanceThemecontroler());

  // Tab Pages
  final List<Widget> _tabs = [
    const HomeTab(),
    // const NotesTab(),
    const TeamTab(),
    const HolidaysTab(),
    const ProfileTab(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialTab;
    _pageController.addListener(_handlePageChange);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _handlePageChange() {
    setState(() {
      _currentIndex = _pageController.page?.round() ?? 0;
    });
  }

  void _onTabTapped(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<bool> _showExitDialog() async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Center(
          child: Text(
            "Exit App".tr,
            style: lmedium.copyWith(fontSize: 18),
          ),
        ),
        content: Text(
          "Are you sure you want to exit?".tr,
          style: lregular.copyWith(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text("Cancel".tr),
          ),
          ElevatedButton(
            onPressed: () => SystemNavigator.pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AttendanceColor.primary,
            ),
            child: Text(
              "Exit".tr,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isDark = _themeController.isdark;

    return WillPopScope(
      onWillPop: _showExitDialog,
      child: Scaffold(
        body: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: _tabs,
        ),
        bottomNavigationBar: _buildBottomNavBar(size, isDark),
      ),
    );
  }

  Widget _buildBottomNavBar(Size size, bool isDark) {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        backgroundColor: isDark ? AttendanceColor.black : Colors.white,
        selectedItemColor: AttendanceColor.primary,
        unselectedItemColor: isDark ? Colors.white54 : Colors.black54,
        showSelectedLabels: true,
        showUnselectedLabels: false,
        selectedFontSize: 12,
        items: [
          _buildNavItem(
            icon: AttendancePngimage.home,
            label: 'Home'.tr,
            isActive: _currentIndex == 0,
            isDark: isDark,
          ),
          // _buildNavItem(
          //   icon: AttendancePngimage.note,
          //   label: 'Leaves'.tr,
          //   isActive: _currentIndex == 1,
          //   isDark: isDark,
          // ),
          _buildCenterNavItem(
            icon: AttendancePngimage.calendar,
            isActive: _currentIndex == 2,
          ),

          _buildNavItem(
            icon: AttendancePngimage.clock,
            label: 'Working Hours'.tr,
            isActive: _currentIndex == 4,
            isDark: isDark,
          ),

          _buildNavItem(
            icon: AttendancePngimage.profile,
            label: 'Profile'.tr,
            isActive: _currentIndex == 5,
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  BottomNavigationBarItem _buildNavItem({
    required String icon,
    required String label,
    required bool isActive,
    required bool isDark,
  }) {
    return BottomNavigationBarItem(
      icon: Image.asset(
        icon,
        height: 24,
        color: isActive 
            ? AttendanceColor.primary 
            : (isDark ? Colors.white54 : Colors.black54),
      ),
      label: label,
    );
  }

  BottomNavigationBarItem _buildCenterNavItem({
    required String icon,
    required bool isActive,
  }) {
    return BottomNavigationBarItem(
      icon: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isActive ? AttendanceColor.primary : Colors.grey.withOpacity(0.2),
        ),
        child: Image.asset(
          icon,
          height: 20,
          color: isActive ? Colors.white : Colors.grey,
        ),
      ),
      label: 'Shifts'.tr,
    );
  }
}

// Tab Pages Implementation
class HomeTab extends StatelessWidget {
  const HomeTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const AttendanceHome();
  }
}

// class NotesTab extends StatelessWidget {
//   const NotesTab({Key? key}) : super(key: key);

//   @override
//   Widget build(BuildContext context) {
//     return const AttendanceNote();
//   }
// }

class TeamTab extends StatelessWidget {
  const TeamTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return  ShiftDashboardScreen();
  }
}


class HolidaysTab extends StatelessWidget {
  const HolidaysTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return  WorkingHoursScreen();
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AttendanceProfile();
  }
}