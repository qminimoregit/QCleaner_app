// import 'package:employee/controllers/auth_controller.dart';
// import 'package:employee/utils/timezone_helper.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:intl/intl.dart';
// import 'package:employee/attendance_gloabelclass/attendance_color.dart';
// import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
// import 'package:employee/attendance_theme/attendance_themecontroller.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';

// class AttendanceApplyLeave extends StatefulWidget {
//   const AttendanceApplyLeave({super.key});

//   @override
//   State<AttendanceApplyLeave> createState() => _AttendanceApplyLeaveState();
// }

// class _AttendanceApplyLeaveState extends State<AttendanceApplyLeave> {
//   dynamic size;
//   double height = 0.00;
//   double width = 0.00;
//   final themedata = Get.put(AttendanceThemecontroler());
//   final _formKey = GlobalKey<FormState>();

//   // Form fields
//   String _leaveType = 'day_off';
//   DateTime? _startDate;
//   DateTime? _endDate;
//   TimeOfDay? _startTime;
//   TimeOfDay? _endTime;
//   final TextEditingController _reasonController = TextEditingController();
//   bool _isLoading = false;

//   @override
//   void dispose() {
//     _reasonController.dispose();
//     super.dispose();
//   }

//   String formatTimeOfDayTo24(TimeOfDay time) {
//     final now = DateTime.now();
//     final dt = DateTime(now.year, now.month, now.day, time.hour, time.minute);
//     return DateFormat('HH:mm:ss').format(dt);
//   }

//   bool _isPastLeaveCutoff() {
//     final now = DateTime.now();
//     // If today is Friday, Saturday, or Sunday (days after cutoff)
//     return now.weekday >= DateTime.friday;
//   }

//   Future<void> _submitLeaveRequest() async {
//     if (!_formKey.currentState!.validate()) return;

//     if (_isPastLeaveCutoff()) {
//       Get.snackbar(
//         'Submission Closed',
//         'Leave requests cannot be submitted after Thursday for the upcoming week\'s roster. '
//             'Please wait until next week to submit your request.',
//         backgroundColor: Colors.orange,
//         colorText: Colors.white,
//         duration: const Duration(seconds: 5),
//       );
//       return;
//     }

//     if (_leaveType == 'short_leave' && (_startTime == null || _endTime == null)) {
//       Get.snackbar('Error', 'Please select start and end time for short leave',
//           backgroundColor: Colors.red, colorText: Colors.white);
//       return;
//     }

//     setState(() => _isLoading = true);
//     final timezone = await getDeviceTimezone();
//     try {
//       final response = await http.post(
//         Uri.parse('https://attendance.qminimore.com.au/api/employee/leave'),
//         headers: {
//           'Content-Type': 'application/json',
//           'Authorization': 'Bearer ${Get.find<AuthController>().token}',
//           'App-Timezone': timezone,
//         },
//         body: jsonEncode({
//           'leave_type': _leaveType,
//           'start_date': DateFormat('yyyy-MM-dd').format(_startDate!),
//           'end_date': _endDate != null
//               ? DateFormat('yyyy-MM-dd').format(_endDate!)
//               : DateFormat('yyyy-MM-dd').format(_startDate!),
//           'start_time': _leaveType == 'short_leave'
//               ? formatTimeOfDayTo24(_startTime!)
//               : '00:00:00',
//           'end_time': _leaveType == 'short_leave'
//               ? formatTimeOfDayTo24(_endTime!)
//               : '23:59:59',
//           'reason': _reasonController.text,
//         }),
//       );

//       final responseData = jsonDecode(response.body);

//       if (response.statusCode == 200 && responseData['success']) {
//         _showSuccessDialog();
//       } else {
//         Get.snackbar('Error', responseData['message'] ?? 'Failed to submit leave request',
//             backgroundColor: Colors.red, colorText: Colors.white);
//       }
//     } catch (e) {
//       Get.snackbar('Error', 'An error occurred: ${e.toString()}',
//           backgroundColor: Colors.red, colorText: Colors.white);
//     } finally {
//       setState(() => _isLoading = false);
//     }
//   }


//   void _showSuccessDialog() {
//     Get.bottomSheet(
//       Container(
//         decoration: BoxDecoration(
//           color: themedata.isdark 
//               ? AttendanceColor.lightblack 
//               : AttendanceColor.white,
//           borderRadius: const BorderRadius.only(
//             topLeft: Radius.circular(30),
//             topRight: Radius.circular(30),
//           ),
//         ),
//         padding: EdgeInsets.symmetric(
//           horizontal: width / 26, 
//           vertical: height / 56
//         ),
//         child: Column(
//           mainAxisSize: MainAxisSize.min,
//           children: [
//             Icon(
//               Icons.check_circle,
//               size: height / 6,
//               color: Colors.green,
//             ),
//             SizedBox(height: height / 56),
//             Text(
//               "Leave Applied Successfully".tr,
//               style: lbold.copyWith(fontSize: 20),
//               textAlign: TextAlign.center,
//             ),
//             SizedBox(height: height / 120),
//             Text(
//               "Your leave request has been submitted".tr,
//               style: lregular.copyWith(fontSize: 14),
//               textAlign: TextAlign.center,
//             ),
//             SizedBox(height: height / 36),
//             ElevatedButton(
//               onPressed: () {
//                 Get.back(); // Close the bottom sheet
//                 Get.back(); // Go back to previous screen
//               },
//               style: ElevatedButton.styleFrom(
//                 backgroundColor: AttendanceColor.primary,
//                 minimumSize: Size(width / 1, height / 15),
//                 shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(10),
//                 ),
//               ),
//               child: Text(
//                 "Done".tr,
//                 style: lregular.copyWith(
//                   fontSize: 14, 
//                   color: AttendanceColor.white
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }

//   Future<void> _selectDate(BuildContext context, bool isStartDate) async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime.now(),
//       lastDate: DateTime(DateTime.now().year + 1),
//       selectableDayPredicate: (DateTime day) {
//         // Show a warning if selecting dates in the next roster week
//         if (_isPastLeaveCutoff()) {
//           final nextSunday = _getNextSunday();
//           if (day.isAfter(nextSunday.subtract(const Duration(days: 1)))) {
//             Get.snackbar(
//               'Notice',
//               'Leave requests for next week cannot be submitted after Thursday',
//               backgroundColor: Colors.orange,
//               duration: const Duration(seconds: 3),
//             );
//             return false;
//           }
//         }
//         return true;
//       },
//     );
    
//     if (picked != null) {
//       setState(() {
//         if (isStartDate) {
//           _startDate = picked;
//           if (_endDate != null && _endDate!.isBefore(_startDate!)) {
//             _endDate = null;
//           }
//         } else {
//           _endDate = picked;
//         }
//       });
//     }
//   }

//   Future<void> _selectTime(BuildContext context, bool isStartTime) async {
//     final TimeOfDay? picked = await showTimePicker(
//       context: context,
//       initialTime: TimeOfDay.now(),
//     );
    
//     if (picked != null) {
//       setState(() {
//         if (isStartTime) {
//           _startTime = picked;
//         } else {
//           _endTime = picked;
//         }
//       });
//     }
//   }

//   DateTime _getNextSunday() {
//     final now = DateTime.now();
//     return now.add(Duration(days: (DateTime.sunday - now.weekday) % 7));
//   }

//   @override
//   Widget build(BuildContext context) {
//     size = MediaQuery.of(context).size;
//     height = size.height;
//     width = size.width;
    
//     return Scaffold(
//       resizeToAvoidBottomInset: true,
//       appBar: AppBar(
//         surfaceTintColor:
//             themedata.isdark ? AttendanceColor.black : AttendanceColor.bgcolor,
//         leading: IconButton(
//           icon: Icon(Icons.chevron_left, size: height / 26),
//           onPressed: () => Get.back(),
//         ),
//         centerTitle: true,
//         title: Text(
//           "Apply Leave".tr,
//           style: lmedium.copyWith(fontSize: 18),
//         ),
//       ),
//       body: SingleChildScrollView(
//         padding: EdgeInsets.symmetric(
//           horizontal: width / 36, 
//           vertical: height / 36
//         ),
//         child: Form(
//           key: _formKey,
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               // Leave Type Selection
//                 if (_isPastLeaveCutoff())
//                 Container(
//                   width: double.infinity,
//                   padding: EdgeInsets.symmetric(
//                     horizontal: width / 36,
//                     vertical: height / 56,
//                   ),
//                   decoration: BoxDecoration(
//                     color: Colors.orange.withOpacity(0.2),
//                     borderRadius: BorderRadius.circular(8),
//                     border: Border.all(color: Colors.orange),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(Icons.info_outline, color: Colors.orange),
//                       SizedBox(width: width / 36),
//                       Expanded(
//                         child: Text(
//                           'Leave requests cannot be submitted after Thursday for the upcoming week\'s roster. '
//                           'You can only request leave for dates after ${DateFormat('MMM dd').format(_getNextSunday())}.',
//                           style: lmedium.copyWith(
//                             fontSize: 12,
//                             color: themedata.isdark 
//                                 ? Colors.orange[200] 
//                                 : Colors.orange[800],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               if (_isPastLeaveCutoff()) SizedBox(height: height / 56),
//               Container(
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(color: AttendanceColor.primary),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Padding(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: width / 36, 
//                         vertical: height / 96
//                       ),
//                       child: Text(
//                         "Leave Type".tr,
//                         style: lmedium.copyWith(
//                           fontSize: 12, 
//                           color: AttendanceColor.primary
//                         ),
//                       ),
//                     ),
//                     DropdownButtonFormField<String>(
//                       value: _leaveType,
//                       items: [
//                         DropdownMenuItem(
//                           value: 'day_off',
//                           child: Text(
//                             "Day Off", 
//                             style: lmedium.copyWith(fontSize: 14)
//                           ),
//                         ),
//                         DropdownMenuItem(
//                           value: 'short_leave',
//                           child: Text(
//                             "Short Leave", 
//                             style: lmedium.copyWith(fontSize: 14)
//                           ),
//                         ),
//                       ],
//                       onChanged: (value) {
//                         setState(() {
//                           _leaveType = value!;
//                           if (_leaveType == 'day_off') {
//                             _startTime = null;
//                             _endTime = null;
//                           }
//                         });
//                       },
//                       decoration: InputDecoration(
//                         border: InputBorder.none,
//                         contentPadding: EdgeInsets.symmetric(
//                           horizontal: width / 36
//                         ),
//                         suffixIcon: Icon(
//                           Icons.keyboard_arrow_down,
//                           size: height / 26,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               SizedBox(height: height / 56),
              
//               // Start Date
//               Container(
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(color: AttendanceColor.primary),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Padding(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: width / 36, 
//                         vertical: height / 96
//                       ),
//                       child: Text(
//                         "Start Date".tr,
//                         style: lmedium.copyWith(
//                           fontSize: 12, 
//                           color: AttendanceColor.primary
//                         ),
//                       ),
//                     ),
//                     InkWell(
//                       onTap: () => _selectDate(context, true),
//                       child: AbsorbPointer(
//                         child: TextFormField(
//                           controller: TextEditingController(
//                             text: _startDate != null 
//                                 ? DateFormat('MMM dd, yyyy').format(_startDate!)
//                                 : '',
//                           ),
//                           validator: (value) {
//                             if (_startDate == null) {
//                               return 'Please select start date';
//                             }
//                             return null;
//                           },
//                           decoration: InputDecoration(
//                             hintText: "Select start date",
//                             hintStyle: lmedium.copyWith(
//                               fontSize: 14, 
//                               color: AttendanceColor.textgray
//                             ),
//                             border: InputBorder.none,
//                             contentPadding: EdgeInsets.symmetric(
//                               horizontal: width / 36
//                             ),
//                             suffixIcon: Padding(
//                               padding: const EdgeInsets.all(6),
//                               child: Icon(
//                                 Icons.calendar_today,
//                                 size: height / 36,
//                                 color: themedata.isdark
//                                     ? AttendanceColor.white
//                                     : AttendanceColor.black,
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               SizedBox(height: height / 56),
              
//               // End Date (for day off)
//               if (_leaveType == 'day_off')
//                 Container(
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: AttendanceColor.primary),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Padding(
//                         padding: EdgeInsets.symmetric(
//                           horizontal: width / 36, 
//                           vertical: height / 96
//                         ),
//                         child: Text(
//                           "End Date".tr,
//                           style: lmedium.copyWith(
//                             fontSize: 12, 
//                             color: AttendanceColor.primary
//                           ),
//                         ),
//                       ),
//                       InkWell(
//                         onTap: () => _selectDate(context, false),
//                         child: AbsorbPointer(
//                           child: TextFormField(
//                             controller: TextEditingController(
//                               text: _endDate != null 
//                                   ? DateFormat('MMM dd, yyyy').format(_endDate!)
//                                   : '',
//                             ),
//                             decoration: InputDecoration(
//                               hintText: "Select end date (optional)",
//                               hintStyle: lmedium.copyWith(
//                                 fontSize: 14, 
//                                 color: AttendanceColor.textgray
//                               ),
//                               border: InputBorder.none,
//                               contentPadding: EdgeInsets.symmetric(
//                                 horizontal: width / 36
//                               ),
//                               suffixIcon: Padding(
//                                 padding: const EdgeInsets.all(6),
//                                 child: Icon(
//                                   Icons.calendar_today,
//                                   size: height / 36,
//                                   color: themedata.isdark
//                                       ? AttendanceColor.white
//                                       : AttendanceColor.black,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               if (_leaveType == 'day_off') SizedBox(height: height / 56),
              
//               // Start Time (for short leave)
//               if (_leaveType == 'short_leave')
//                 Container(
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: AttendanceColor.primary),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Padding(
//                         padding: EdgeInsets.symmetric(
//                           horizontal: width / 36, 
//                           vertical: height / 96
//                         ),
//                         child: Text(
//                           "Start Time".tr,
//                           style: lmedium.copyWith(
//                             fontSize: 12, 
//                             color: AttendanceColor.primary
//                           ),
//                         ),
//                       ),
//                       InkWell(
//                         onTap: () => _selectTime(context, true),
//                         child: AbsorbPointer(
//                           child: TextFormField(
//                             controller: TextEditingController(
//                               text: _startTime != null 
//                                   ? _startTime!.format(context)
//                                   : '',
//                             ),
//                             validator: (value) {
//                               if (_leaveType == 'short_leave' && _startTime == null) {
//                                 return 'Please select start time';
//                               }
//                               return null;
//                             },
//                             decoration: InputDecoration(
//                               hintText: "Select start time",
//                               hintStyle: lmedium.copyWith(
//                                 fontSize: 14, 
//                                 color: AttendanceColor.textgray
//                               ),
//                               border: InputBorder.none,
//                               contentPadding: EdgeInsets.symmetric(
//                                 horizontal: width / 36
//                               ),
//                               suffixIcon: Padding(
//                                 padding: const EdgeInsets.all(6),
//                                 child: Icon(
//                                   Icons.access_time,
//                                   size: height / 36,
//                                   color: themedata.isdark
//                                       ? AttendanceColor.white
//                                       : AttendanceColor.black,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               if (_leaveType == 'short_leave') SizedBox(height: height / 56),
              
//               // End Time (for short leave)
//               if (_leaveType == 'short_leave')
//                 Container(
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: AttendanceColor.primary),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Padding(
//                         padding: EdgeInsets.symmetric(
//                           horizontal: width / 36, 
//                           vertical: height / 96
//                         ),
//                         child: Text(
//                           "End Time".tr,
//                           style: lmedium.copyWith(
//                             fontSize: 12, 
//                             color: AttendanceColor.primary
//                           ),
//                         ),
//                       ),
//                       InkWell(
//                         onTap: () => _selectTime(context, false),
//                         child: AbsorbPointer(
//                           child: TextFormField(
//                             controller: TextEditingController(
//                               text: _endTime != null 
//                                   ? _endTime!.format(context)
//                                   : '',
//                             ),
//                             validator: (value) {
//                               if (_leaveType == 'short_leave' && _endTime == null) {
//                                 return 'Please select end time';
//                               }
//                               if (_startTime != null && 
//                                   _endTime != null && 
//                                   _endTime!.hour * 60 + _endTime!.minute <= 
//                                   _startTime!.hour * 60 + _startTime!.minute) {
//                                 return 'End time must be after start time';
//                               }
//                               return null;
//                             },
//                             decoration: InputDecoration(
//                               hintText: "Select end time",
//                               hintStyle: lmedium.copyWith(
//                                 fontSize: 14, 
//                                 color: AttendanceColor.textgray
//                               ),
//                               border: InputBorder.none,
//                               contentPadding: EdgeInsets.symmetric(
//                                 horizontal: width / 36
//                               ),
//                               suffixIcon: Padding(
//                                 padding: const EdgeInsets.all(6),
//                                 child: Icon(
//                                   Icons.access_time,
//                                   size: height / 36,
//                                   color: themedata.isdark
//                                       ? AttendanceColor.white
//                                       : AttendanceColor.black,
//                                 ),
//                               ),
//                             ),
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               if (_leaveType == 'short_leave') SizedBox(height: height / 56),
              
//               // Reason for Leave
//               Container(
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(10),
//                   border: Border.all(color: AttendanceColor.primary),
//                 ),
//                 child: Column(
//                   crossAxisAlignment: CrossAxisAlignment.start,
//                   children: [
//                     Padding(
//                       padding: EdgeInsets.symmetric(
//                         horizontal: width / 36, 
//                         vertical: height / 96
//                       ),
//                       child: Text(
//                         "Reason for Leave".tr,
//                         style: lmedium.copyWith(
//                           fontSize: 12, 
//                           color: AttendanceColor.primary
//                         ),
//                       ),
//                     ),
//                     TextFormField(
//                       controller: _reasonController,
//                       maxLines: 3,
//                       validator: (value) {
//                         if (value == null || value.isEmpty) {
//                           return 'Please enter a reason';
//                         }
//                         return null;
//                       },
//                       decoration: InputDecoration(
//                         hintText: "Enter your reason...",
//                         hintStyle: lmedium.copyWith(
//                           fontSize: 14, 
//                           color: AttendanceColor.textgray
//                         ),
//                         border: InputBorder.none,
//                         contentPadding: EdgeInsets.symmetric(
//                           horizontal: width / 36,
//                           vertical: height / 56
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               SizedBox(height: height / 36),
              
//               // Submit Button
//               ElevatedButton(
//                 onPressed: _isLoading ? null : _submitLeaveRequest,
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: AttendanceColor.primary,
//                   minimumSize: Size(width / 1, height / 15),
//                   shape: RoundedRectangleBorder(
//                     borderRadius: BorderRadius.circular(10),
//                   ),
//                 ),
//                 child: _isLoading
//                     ? CircularProgressIndicator(color: Colors.white)
//                     : Text(
//                         "Apply Leave".tr,
//                         style: lregular.copyWith(
//                           fontSize: 14, 
//                           color: AttendanceColor.white
//                         ),
//                       ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }