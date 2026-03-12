// import 'package:employee/attendance_gloabelclass/attendance_color.dart';
// import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
// import 'package:employee/attendance_gloabelclass/attendance_icons.dart';
// import 'package:employee/attendance_theme/attendance_themecontroller.dart';
// import 'package:employee/auth/login_screen.dart';
// import 'package:employee/controllers/auth_controller.dart';
// import 'package:employee/pages/attendance_applyleave.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';

// class AttendanceNote extends StatefulWidget {
//   const AttendanceNote({super.key});

//   @override
//   State<AttendanceNote> createState() => _AttendanceNoteState();
// }

// class _AttendanceNoteState extends State<AttendanceNote> {
//   dynamic size;
//   double height = 0.00;
//   double width = 0.00;
//   final themedata = Get.put(AttendanceThemecontroler());
//   bool isLoading = true;

//   // Leave statistics
//   List title = ["Leave Approved", "Leave Pending", "Leave Rejected"];
//   List border = [
//     AttendanceColor.green,
//     AttendanceColor.teal,
//     AttendanceColor.orange
//   ];
//   List color = [
//     AttendanceColor.lightgreen,
//     AttendanceColor.lightteal,
//     AttendanceColor.lightorange
//   ];
//   List<String> type = ["0", "0", "0"];

//   // Tab selection
//   List title1 = ["Upcoming", "Past"];
//   int selected = 0;

//   // Leave data
//   List<dynamic> leaveRequests = [];
//   List<dynamic> pendingLeaves = [];
//   List<dynamic> approvedLeaves = [];
//   List<dynamic> rejectedLeaves = [];

//   final AuthController authController = Get.find<AuthController>();

//   @override
//   void initState() {
//     super.initState();
//     _fetchLeaveData();
//   }
// Future<void> _fetchLeaveData() async {
//   try {
//     if (!mounted) return;
//     setState(() {
//       isLoading = true;
//     });

//     if (!authController.isAuthenticated) {
//       WidgetsBinding.instance.addPostFrameCallback((_) {
//         Get.offAll(() => const LoginScreen());
//       });
//       return;
//     }

//     final prefs = await SharedPreferences.getInstance();
//     final projectId = prefs.getInt('project_id') ?? 1;

//     final response = await http.get(
//       Uri.parse('https://attendance.qminimore.com.au/api/leave-requests/list?project_id=$projectId'),
//       headers: {
//         'Authorization': 'Bearer ${authController.token}',
//         'Content-Type': 'application/json',
//       },
//     );

//     if (response.statusCode == 200) {
//       final data = json.decode(response.body);
//       print("📦 Raw API response: $data");

//       if (!mounted) return;
//       setState(() {
//         type = [
//           data['stats']['approved'].toString(),
//           data['stats']['pending'].toString(),
//           data['stats']['rejected'].toString(),
//         ];
//         leaveRequests = data['requests'] ?? [];
//         pendingLeaves = leaveRequests.where((req) => req['status'] == 'pending').toList();
//         approvedLeaves = leaveRequests.where((req) => req['status'] == 'approved').toList();
//         rejectedLeaves = leaveRequests.where((req) => req['status'] == 'rejected').toList();
//         isLoading = false;
//       });
//     } else {
//       if (!mounted) return;
//       setState(() {
//         isLoading = false;
//       });

//       if (response.statusCode == 401) {
//         authController.logout();
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           Get.offAll(() => const LoginScreen());
//         });
//       } else {
//         Get.snackbar('Error', 'Failed to load leave data');
//       }
//     }
//   } catch (e) {
//     print('❌ Error fetching leave data: $e');
//     if (!mounted) return;
//     setState(() {
//       isLoading = false;
//     });
//   }
// }


// @override
// Widget build(BuildContext context) {
//   size = MediaQuery.of(context).size;
//   height = size.height;
//   width = size.width;

//   return Scaffold(
//     appBar: AppBar(
//       surfaceTintColor:
//           themedata.isdark ? AttendanceColor.black : AttendanceColor.bgcolor,
//       leadingWidth: width / 1,
//       leading: Padding(
//         padding: EdgeInsets.symmetric(horizontal: width / 36),
//         child: Row(
//           children: [
//             Text("All Leaves".tr, style: lmedium.copyWith(fontSize: 18)),
//             const Spacer(),

//             // Refresh Icon
//             InkWell(
//               splashColor: AttendanceColor.transparent,
//               highlightColor: AttendanceColor.transparent,
//               onTap: () {
//                 _fetchLeaveData(); // Refresh manually
//               },
//               child: Icon(
//                 Icons.refresh,
//                 size: height / 36,
//                 color: themedata.isdark
//                     ? AttendanceColor.white
//                     : AttendanceColor.black,
//               ),
//             ),
//             SizedBox(width: width / 36),

//             // Apply Leave Button
//             InkWell(
//               splashColor: AttendanceColor.transparent,
//               highlightColor: AttendanceColor.transparent,
//               onTap: () async {
//                 final result = await Navigator.push(
//                   context,
//                   MaterialPageRoute(
//                     builder: (context) => const AttendanceApplyLeave(),
//                   ),
//                 );

//                 if (result == true) {
//                   _fetchLeaveData(); // Auto refresh after leave applied
//                 }
//               },
//               child: Image.asset(
//                 AttendancePngimage.addsquare,
//                 height: height / 36,
//                 color: themedata.isdark
//                     ? AttendanceColor.white
//                     : AttendanceColor.black,
//               ),
//             ),
//           ],
//         ),
//       ),
//     ),
//     body: isLoading
//         ? const Center(child: CircularProgressIndicator())
//         : SingleChildScrollView(
//             child: Padding(
//               padding: EdgeInsets.symmetric(
//                   horizontal: width / 36, vertical: height / 36),
//               child: Column(
//                 children: [
//                   // Leave statistics grid
//                   GridView.builder(
//                     itemCount: title.length,
//                     shrinkWrap: true,
//                     physics: const NeverScrollableScrollPhysics(),
//                     gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
//                       crossAxisCount: 3,
//                       mainAxisSpacing: 10,
//                       crossAxisSpacing: 10,
//                       childAspectRatio: 0.85,
//                     ),
//                     itemBuilder: (context, index) {
//                       return Container(
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(20),
//                           border: Border.all(color: border[index]),
//                           color: color[index],
//                         ),
//                         child: Padding(
//                           padding: EdgeInsets.symmetric(
//                               horizontal: width / 36, vertical: height / 56),
//                           child: Column(
//                             mainAxisAlignment: MainAxisAlignment.center,
//                             crossAxisAlignment: CrossAxisAlignment.start,
//                             children: [
//                               Expanded(
//                                 child: Text(
//                                   title[index],
//                                   style: lmedium.copyWith(fontSize: 16),
//                                   maxLines: 2,
//                                   overflow: TextOverflow.ellipsis,
//                                 ),
//                               ),
//                               SizedBox(height: height / 76),
//                               Text(
//                                 type[index],
//                                 style: lmedium.copyWith(
//                                     fontSize: 20, color: border[index]),
//                               ),
//                             ],
//                           ),
//                         ),
//                       );
//                     },
//                   ),
//                   SizedBox(height: height / 36),

//                   // Tabs
//                   Container(
//                     width: width / 1,
//                     height: height / 15,
//                     decoration: BoxDecoration(
//                       borderRadius: BorderRadius.circular(10),
//                       color: themedata.isdark
//                           ? Colors.white12
//                           : AttendanceColor.lightgrey,
//                     ),
//                     child: ListView.separated(
//                       scrollDirection: Axis.horizontal,
//                       shrinkWrap: true,
//                       physics: const NeverScrollableScrollPhysics(),
//                       itemBuilder: (context, index) {
//                         return InkWell(
//                           splashColor: AttendanceColor.transparent,
//                           highlightColor: AttendanceColor.transparent,
//                           onTap: () {
//                             setState(() {
//                               selected = index;
//                             });
//                           },
//                           child: Container(
//                             width: width / 2.5,
//                             decoration: BoxDecoration(
//                               borderRadius: BorderRadius.circular(10),
//                               color: selected == index
//                                   ? AttendanceColor.primary
//                                   : AttendanceColor.transparent,
//                             ),
//                             child: Center(
//                               child: Text(
//                                 title1[index],
//                                 style: lregular.copyWith(
//                                   fontSize: 14,
//                                   color: selected == index
//                                       ? AttendanceColor.white
//                                       : themedata.isdark
//                                           ? AttendanceColor.white
//                                           : AttendanceColor.black,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         );
//                       },
//                       separatorBuilder: (context, index) => const SizedBox(),
//                       itemCount: title1.length,
//                     ),
//                   ),
//                   SizedBox(height: height / 36),

//                   // Content based on selected tab
//                   if (selected == 0)
//                     _buildLeaveList(pendingLeaves, "No pending leaves")
//                   else
//                     _buildLeaveList(approvedLeaves, "No approved leaves"),
//                 ],
//               ),
//             ),
//           ),
//   );
// }


// Widget _buildLeaveList(List<dynamic> leaves, String emptyMessage) {
//   return leaves.isEmpty
//       ? Center(
//           child: Padding(
//             padding: EdgeInsets.only(top: height / 4),
//             child: Text(emptyMessage, style: lmedium.copyWith(fontSize: 16)),
//           ),
//         )
//       : ListView.separated(
//           shrinkWrap: true,
//           physics: const NeverScrollableScrollPhysics(),
//           itemCount: leaves.length,
//           itemBuilder: (context, index) {
//             final leave = leaves[index];
//             return Container(
//               width: width / 1,
//               decoration: BoxDecoration(
//                 borderRadius: BorderRadius.circular(10),
//                 color: themedata.isdark
//                     ? AttendanceColor.lightblack
//                     : AttendanceColor.white),
//               child: Padding(
//                 padding: EdgeInsets.symmetric(
//                     horizontal: width / 36, vertical: height / 56),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Text("Date", style: lregular.copyWith(fontSize: 12)),
//                         Container(
//                           decoration: BoxDecoration(
//                             borderRadius: BorderRadius.circular(10),
//                             color: leave['status'] == 'approved'
//                                 ? AttendanceColor.lightgreen
//                                 : leave['status'] == 'rejected'
//                                     ? AttendanceColor.lightorange
//                                     : AttendanceColor.lightteal,
//                           ),
//                           child: Padding(
//                             padding: EdgeInsets.symmetric(
//                                 horizontal: width / 36, vertical: height / 96),
//                             child: Text(
//                               leave['status'].toString().toUpperCase(),
//                               style: lregular.copyWith(
//                                 fontSize: 12,
//                                 color: leave['status'] == 'approved'
//                                     ? AttendanceColor.green
//                                     : leave['status'] == 'rejected'
//                                         ? AttendanceColor.orange
//                                         : AttendanceColor.teal,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ],
//                     ),
//                     SizedBox(height: height / 56),
// Text(
//   leave['leave_type'] == 'short_leave'
//       ? "${leave['start_date']} ${leave['start_time']} - ${leave['end_time']}"
//       : "${leave['start_date']} - ${leave['end_date']}",
//   style: lsemiBold.copyWith(fontSize: 14),
// ),

//                     SizedBox(height: height / 56),
//                     const Divider(),
//                     SizedBox(height: height / 56),
//                     Row(
//                       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                       children: [
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Employee", style: lregular.copyWith(fontSize: 12)),
//                             SizedBox(height: height / 200),
//                             Text(
//                               leave['user']?['name'] ?? "N/A",
//                               style: lmedium.copyWith(fontSize: 14)),
//                           ],
//                         ),
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Days", style: lregular.copyWith(fontSize: 12)),
//                             SizedBox(height: height / 200),
//                             Text(
//                               "${DateTime.parse(leave['end_date']).difference(DateTime.parse(leave['start_date'])).inDays + 1} Days",
//                               style: lmedium.copyWith(fontSize: 14)),
//                           ],
//                         ),
//                         Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             Text("Status", style: lregular.copyWith(fontSize: 12)),
//                             SizedBox(height: height / 200),
//                             Text(
//                               leave['status'].toString().toUpperCase(),
//                               style: lmedium.copyWith(fontSize: 14)),
//                           ],
//                         )
//                       ],
//                     ),
//                   ],
//                 ),
//               ),
//             );
//           },
//           separatorBuilder: (context, index) => SizedBox(height: height / 56),
//         );
// }
// }