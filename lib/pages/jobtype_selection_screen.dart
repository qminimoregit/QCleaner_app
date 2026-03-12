import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/controllers/auth_controller.dart'; // <-- import your AuthController
import 'package:employee/pages/joblist_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class JobTypeSelectionScreen extends StatelessWidget {
  final themedata = Get.find<AttendanceThemecontroler>();
  final authController = Get.find<AuthController>();

  JobTypeSelectionScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    // Get the user role dynamically
    final userRole = authController.getUserRole().toLowerCase(); // e.g. "contractor" or "subcontractor"

    final List<Map<String, dynamic>> types = [
      {
        'type': 'adhoc', 
        'label': 'Adhoc Jobs', 
        'icon': Icons.flash_on,
        'color': AttendanceColor.orange
      },
      {
        'type': 'periodic', 
        'label': 'Periodic Jobs', 
        'icon': Icons.repeat,
        'color': AttendanceColor.teal
      },
      {
        'type': 'jobrequest', 
        'label': 'Job Requests', 
        'icon': Icons.assignment,
        'color': AttendanceColor.primary
      },
    ];

    // Subcontractors: You may want to show all jobs (skip job type filtering) or keep the selection for filtering by type
    final showTypeSelection = userRole == 'contractor'; // For subcontractor, you may skip this step

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Select Job Type',
          style: lsemiBold.copyWith(fontSize: 18),
        ),
        surfaceTintColor: themedata.isdark 
            ? AttendanceColor.black 
            : AttendanceColor.bgcolor,
      ),
      body: Padding(
        padding: EdgeInsets.all(width / 24),
        child: showTypeSelection
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Available Job Types',
                    style: lsemiBold.copyWith(fontSize: 16),
                  ),
                  SizedBox(height: height / 40),
                  Expanded(
                    child: ListView.separated(
                      itemCount: types.length,
                      separatorBuilder: (context, index) => SizedBox(height: height / 80),
                      itemBuilder: (context, index) {
                        final type = types[index];
                        return Card(
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          color: themedata.isdark 
                              ? AttendanceColor.lightblack 
                              : AttendanceColor.white,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JobListScreen(
                                    jobType: type['type'] as String,
                                    userRole: userRole,
                                  ),
                                ),
                              );
                            },
                            child: Padding(
                              padding: EdgeInsets.all(width / 20),
                              child: Row(
                                children: [
                                  Container(
                                    width: height / 16,
                                    height: height / 16,
                                    decoration: BoxDecoration(
                                      color: type['color'].withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      type['icon'] as IconData,
                                      color: type['color'],
                                      size: height / 30,
                                    ),
                                  ),
                                  SizedBox(width: width / 20),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          type['label'] as String,
                                          style: lbold.copyWith(fontSize: 16),
                                        ),
                                        SizedBox(height: height / 200),
                                        Text(
                                          'View all ${type['label']}',
                                          style: lregular.copyWith(
                                            fontSize: 12,
                                            color: AttendanceColor.textgray,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: themedata.isdark 
                                        ? Colors.white70 
                                        : Colors.black54,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              )
            : // For subcontractors, just show all jobs (skip type selection, but you could add tabs if you want filtering)
              Center(
                child: ElevatedButton.icon(
                  icon: Icon(Icons.assignment_turned_in),
                  label: Text('View My Assigned Jobs'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AttendanceColor.primary,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    textStyle: lbold.copyWith(fontSize: 18),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => JobListScreen(
                          jobType: '', // Or add filter support if you want tabs/filters
                          userRole: userRole,
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}
