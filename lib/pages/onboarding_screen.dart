import 'package:employee/attendance_gloabelclass/attendance_icons.dart';
import 'package:employee/auth/attendance_signinout_screen.dart';
import 'package:employee/auth/attendance_signup.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/auth/login_screen.dart';

class OnboardingScreen extends StatelessWidget {
  final themedata = Get.put(AttendanceThemecontroler());

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: themedata.isdark
                ? [
                    Colors.blueGrey[900]!, // Dark background start
                    Colors.blueGrey[800]!, // Dark background end
                  ]
                : [
                    Colors.blue[50]!, // Light background start
                    Colors.white,    // Light background end
                  ],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: width / 12),
            child: Column(
              children: [
                // Top spacer
                SizedBox(height: height * 0.05),
                
                // App Logo with subtle shadow
                Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/images/QCleaner.png',
                    height: height / 4.5,
                    fit: BoxFit.contain,
                  ),
                ),
                
                // Welcome text with animated underline
                SizedBox(height: height / 25),
                Column(
                  children: [
                    Text(
                      'Welcome to QCleaner'.tr,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                        color: themedata.isdark
                            ? Colors.white
                            : Colors.blue[900],
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 8),
                    Container(
                      width: 80,
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue[400]!,
                            Colors.lightBlue[300]!,
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                
                // Subtitle
                SizedBox(height: height / 40),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: width / 10),
                  child: Text(
                    'Manage your attendance and account with ease'.tr,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: themedata.isdark
                          ? Colors.blueGrey[300]
                          : Colors.blueGrey[600],
                      height: 1.5,
                    ),
                  ),
                ),
                
                // Spacer to push buttons down
                Spacer(),
                
                // Buttons Section
                Column(
                  children: [
                    // Attendance Button with gradient
                    Container(
                      width: double.infinity,
                      height: height / 14,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue[600]!,
                            Colors.lightBlue[400]!,
                          ],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.blue.withOpacity(0.3),
                            blurRadius: 15,
                            offset: Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AttendanceSignInOutScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          'Clock In/Out'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                    
                    SizedBox(height: height / 40),
                    
                    // Account Login Button with modern outline style
                    Container(
                      width: double.infinity,
                      height: height / 14,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: themedata.isdark
                              ? Colors.blueGrey[400]!
                              : Colors.blue[600]!,
                          width: 1.5,
                        ),
                      ),
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const LoginScreen(),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: themedata.isdark
                              ? Colors.transparent
                              : Colors.white,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          'Account Login'.tr,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: themedata.isdark
                                ? Colors.white
                                : Colors.blue[600],
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),


                    SizedBox(height: height / 40),

// Register Button with modern outline style
Container(
  width: double.infinity,
  height: height / 14,
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: themedata.isdark
          ? Colors.greenAccent[100]!
          : Colors.blue[600]!,
      width: 1.5,
    ),
  ),
  child: ElevatedButton(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AttendanceSignup(),
        ),
      );
    },
    style: ElevatedButton.styleFrom(
      backgroundColor: themedata.isdark
          ? Colors.transparent
          : Colors.white,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      padding: EdgeInsets.zero,
    ),
    child: Text(
      'Sign Up'.tr,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: themedata.isdark
            ? Colors.greenAccent[100]
            : Colors.blue[600],
        letterSpacing: 0.5,
      ),
    ),
  ),
),

                    
                    // Version and copyright
                    SizedBox(height: height / 20),
                    Text(
                      'Version 1.0.0'.tr,
                      style: TextStyle(
                        fontSize: 12,
                        color: themedata.isdark
                            ? Colors.blueGrey[400]
                            : Colors.blueGrey[500],
                      ),
                    ),
                    SizedBox(height: 10),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}