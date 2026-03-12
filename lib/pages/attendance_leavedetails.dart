// import 'package:employee/attendance_gloabelclass/attendance_color.dart';
// import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
// import 'package:employee/attendance_theme/attendance_themecontroller.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';

// class AttendanceLeaveDetails extends StatefulWidget {
//   const AttendanceLeaveDetails({super.key});

//   @override
//   State<AttendanceLeaveDetails> createState() => _AttendanceLeaveDetailsState();
// }

// class _AttendanceLeaveDetailsState extends State<AttendanceLeaveDetails> {
//   dynamic size;
//   double height = 0.00;
//   double width = 0.00;
//   final themedata = Get.put(AttendanceThemecontroler());

//   @override
//   Widget build(BuildContext context) {
//     size = MediaQuery.of(context).size;
//     height = size.height;
//     width = size.width;
//     return Scaffold(
//       resizeToAvoidBottomInset: false,
//       appBar: AppBar(
//         surfaceTintColor:
//             themedata.isdark ? AttendanceColor.black : AttendanceColor.bgcolor,
//         leading: InkWell(
//           splashColor: AttendanceColor.transparent,
//           highlightColor: AttendanceColor.transparent,
//           onTap: () {
//             Navigator.pop(context);
//           },
//           child: Icon(
//             Icons.chevron_left,
//             size: height / 26,
//           ),
//         ),
//         centerTitle: true,
//         title: Text(
//           "Leave_Details".tr,
//           style: lmedium.copyWith(fontSize: 18),
//         ),
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: EdgeInsets.symmetric(
//               horizontal: width / 36, vertical: height / 36),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 "Title".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "Sick Leave".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Leave_Type".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "Medical Leave".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Date".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "April 15, 2023 - April 18, 2023".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Reason".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "I need to take a medical leave.".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Applied_on".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "February 20, 2023".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Contact_Number".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "(603) 555-0123".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Status".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "Pending".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 96,
//               ),
//               const Divider(),
//               SizedBox(
//                 height: height / 96,
//               ),
//               Text(
//                 "Approved_by".tr,
//                 style: lregular.copyWith(
//                     fontSize: 12, color: AttendanceColor.textgray),
//               ),
//               Text(
//                 "Michael Mitc".tr,
//                 style: lregular.copyWith(
//                   fontSize: 16,
//                 ),
//               ),
//               SizedBox(
//                 height: height / 26,
//               ),
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Container(
//                     height: height / 15,
//                     width: width / 2.2,
//                     decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(10),
//                         color: AttendanceColor.orange),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(
//                           Icons.cancel_outlined,
//                           size: height / 36,
//                           color: AttendanceColor.white,
//                         ),
//                         SizedBox(
//                           width: width / 36,
//                         ),
//                         Text(
//                           "Reject",
//                           style: lregular.copyWith(
//                             fontSize: 16,
//                             color: AttendanceColor.white,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                   Container(
//                     height: height / 15,
//                     width: width / 2.2,
//                     decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(10),
//                         color: AttendanceColor.teal),
//                     child: Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(
//                           Icons.check_circle_outline,
//                           size: height / 36,
//                           color: AttendanceColor.white,
//                         ),
//                         SizedBox(
//                           width: width / 36,
//                         ),
//                         Text(
//                           "Accept",
//                           style: lregular.copyWith(
//                             fontSize: 16,
//                             color: AttendanceColor.white,
//                           ),
//                         ),
//                       ],
//                     ),
//                   )
//                 ],
//               )
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
