import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  final themedata = Get.put(AttendanceThemecontroler());

  @override
  Widget build(BuildContext context) {
    final textColor = themedata.isdark ? AttendanceColor.white : AttendanceColor.black;

    return Scaffold(
      appBar: AppBar(
        title: Text("Privacy & Policy", style: lmedium.copyWith(color: textColor)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      backgroundColor: themedata.isdark ? AttendanceColor.black : AttendanceColor.white,
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: "1. Introduction"),
              SectionText(text:
                  "Welcome to QCleaner! This Privacy Policy explains how we collect, use, and protect your information when you use our app."),

              SectionHeader(title: "2. Information We Collect"),
              SectionText(text:
                  "• Personal details like your name and phone number.\n"
                  "• Attendance data including sign-in/sign-out times and locations.\n"
                  "• Selfie images for verification purposes.\n"
                  "• Project or job-related assignments.\n"
                  "• Device and usage data such as IP address and device type."),

              SectionHeader(title: "3. How We Use Your Information"),
              SectionText(text:
                  "• To verify your identity during attendance sign-in/out.\n"
                  "• To manage shift assignments and project tracking.\n"
                  "• To improve app security and performance.\n"
                  "• To comply with company policies or legal requirements."),

              SectionHeader(title: "4. Data Storage & Security"),
              SectionText(text:
                  "All data is securely stored and encrypted. Only authorized users and managers have access. We implement industry-standard security practices to prevent unauthorized access."),

              SectionHeader(title: "5. Sharing of Information"),
              SectionText(text:
                  "We do not share your personal data with third parties, except when required by law or with your employer’s permission."),

              SectionHeader(title: "6. Your Rights"),
              SectionText(text:
                  "You have the right to access, update, or delete your data. Please contact your HR manager or admin for data-related requests."),

              SectionHeader(title: "7. Updates to Policy"),
              SectionText(text:
                  "This policy may be updated periodically. You will be notified of any significant changes within the app."),

              SectionHeader(title: "8. Contact Us"),
              SectionText(text:
                  "If you have questions about this policy, please contact your HR department or email us at support@qminimore.com.au"),
              
              SizedBox(height: 30),
              Center(
                child: Text(
                  "Last updated: May 2025",
                  style: lregular.copyWith(
                    color: themedata.isdark
                        ? AttendanceColor.textgray
                        : AttendanceColor.textgray.withOpacity(0.6),
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  final String title;
  SectionHeader({required this.title});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Text(
        title,
        style: lmedium.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class SectionText extends StatelessWidget {
  final String text;
  SectionText({required this.text});
  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: lregular.copyWith(fontSize: 15, height: 1.5),
    );
  }
}
