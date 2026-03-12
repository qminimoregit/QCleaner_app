import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:employee/auth/login_screen.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/pages/edit_profile_screen.dart';
import 'package:employee/pages/forgot_password_screen.dart';
import 'package:employee/pages/privacy_policy_screen.dart';
import 'package:employee/pages/user_profile_screen.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_gloabelclass/attendance_icons.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:path/path.dart' as path;
import 'package:shimmer/shimmer.dart';

class AttendanceProfile extends StatefulWidget {
  const AttendanceProfile({Key? key}) : super(key: key);

  @override
  State<AttendanceProfile> createState() => _AttendanceProfileState();
}

class _AttendanceProfileState extends State<AttendanceProfile> {
  dynamic size;
  double height = 0.00;
  double width = 0.00;
  bool isdark = true;
  bool isLoading = true;
  File? _profileImage;
  String? _profileImageUrl;

  // User data variables
  String userName = "";
  String projectName = "No Project";

  final themedata = Get.put(AttendanceThemecontroler());
    final authController = Get.find<AuthController>();
  final ImagePicker _picker = ImagePicker();

@override
void initState() {
  super.initState();
  _loadUserData();
  _loadProfileImage(); // ✅ Load profile picture on screen load
}

void _confirmDeleteUser() {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text("Delete Account".tr),
      content: Text("Are you sure you want to delete your account?".tr),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text("Cancel".tr),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            _deleteUser(); // 👉 Call the deletion method
          },
          child: Text("Yes, Delete".tr, style: TextStyle(color: Colors.red)),
        ),
      ],
    ),
  );
}

Future<void> _deleteUser() async {
  try {
    setState(() => isLoading = true);

    final token = authController.token;
    if (token == null || token.isEmpty) {
      Get.offAll(() => const LoginScreen());
      return;
    }

    final response = await http.patch(
      Uri.parse('https://clean.qldqualityclean.com.au/api/deactivate-user'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'active': 0}), // 👈 Set user as inactive
    );

    if (response.statusCode == 200) {
      Get.snackbar('Success', 'Your account has been deleted',
          backgroundColor: Colors.green, colorText: Colors.white);

      await authController.logout();
      Get.offAll(() => const LoginScreen());
    } else {
      final error = jsonDecode(response.body);
      throw Exception(error['message'] ?? 'Failed to delete account');
    }
  } catch (e) {
    Get.snackbar('Error', e.toString(),
        backgroundColor: Colors.red, colorText: Colors.white);
  } finally {
    setState(() => isLoading = false);
  }
}



  Future<void> _loadUserData() async {
    try {
      String? token = authController.token;

      if (token == null || token.isEmpty) {
        await authController.loadAuthState();
        token = authController.token;
        if (token == null || token.isEmpty) {
          Get.offAll(() => const LoginScreen());
          return;
        }
      }

      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/employee/dashboard'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final user = data['user'];
          final project = data['project'];
          setState(() {
            userName = user['name'] ?? "User";
            projectName = project != null ? project['project_name'] : "No Project";
          });
        }
      } else {
        debugPrint('Failed to load user data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error loading user data: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }
Future<void> _loadProfileImage() async {
  try {
    final token = authController.token;
    if (token == null || token.isEmpty) return;

    final response = await http.get(
      Uri.parse('https://clean.qldqualityclean.com.au/api/contractor-profile'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final profile = data['profile'];
      if (data['success'] == true && profile != null && profile['profile_picture'] != null) {
        setState(() {
          _profileImageUrl = profile['profile_picture'];
        });
      }
    }
  } catch (e) {
    debugPrint('Error fetching profile picture: $e');
  }
}



  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() => _profileImage = File(image.path));
        await _uploadProfilePicture();
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to pick image: $e');
    }
  }

Future<void> _uploadProfilePicture() async {
  if (_profileImage == null) return;

  setState(() => isLoading = true);

  try {
    final token = authController.token;
    if (token == null || token.isEmpty) {
      debugPrint('❌ No auth token found');
      Get.offAll(() => const LoginScreen());
      return;
    }

    final file = _profileImage!;
    final fileLengthKB = (await file.length()) / 1024;
    final extension = path.extension(file.path);

    debugPrint('📁 File Info:');
    debugPrint(' - Path: ${file.path}');
    debugPrint(' - Size: ${fileLengthKB.toStringAsFixed(2)} KB');
    debugPrint(' - Extension: $extension');

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://clean.qldqualityclean.com.au/api/contractor-profile/picture'),
    );

    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });

    final contentType = _getContentTypeFromExtension(extension);
    final multipartFile = await http.MultipartFile.fromPath(
      'profile_picture',
      file.path,
      contentType: contentType,
    );
    request.files.add(multipartFile);

    final response = await request.send().timeout(const Duration(seconds: 30));
    final responseBody = await response.stream.bytesToString();

    debugPrint('⚡️ Response Status: ${response.statusCode}');
    debugPrint('📥 Raw Response Body: $responseBody');

    if (response.statusCode == 200) {
      final data = json.decode(responseBody);
      if (data['success'] == true) {
final rawUrl = data['profile_picture']?.toString();
if (rawUrl == null || rawUrl == 'null') {
  throw Exception("Invalid profile picture URL");
}

        final cacheBustedUrl = '$rawUrl?v=${DateTime.now().millisecondsSinceEpoch}';
  await _loadProfileImage();
        setState(() {
          _profileImageUrl = cacheBustedUrl;
          _profileImage = null;
        });

        Get.snackbar('Success', 'Profile picture updated',
            backgroundColor: Colors.green, colorText: Colors.white);
      } else {
        throw Exception(data['message'] ?? 'Unknown upload error');
      }
    } else {
      throw Exception('Upload failed: ${response.statusCode}\n$responseBody');
    }
  } catch (e) {
    debugPrint('💥 Upload Exception: $e');
    Get.snackbar('Upload Failed', e.toString(),
        duration: const Duration(seconds: 5),
        backgroundColor: Colors.red,
        colorText: Colors.white);
  } finally {
    setState(() => isLoading = false);
  }
}

MediaType _getContentTypeFromExtension(String extension) {
  switch (extension.toLowerCase()) {
    case '.jpg':
    case '.jpeg':
      return MediaType('image', 'jpeg');
    case '.png':
      return MediaType('image', 'png');
    case '.webp':
      return MediaType('image', 'webp');
    default:
      return MediaType('image', 'jpeg');
  }
}


  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text('Profile'.tr, style: TextStyle(fontWeight: FontWeight.bold, color: themedata.isdark ? Colors.white : Colors.black)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.white,
      ),
      body: isLoading ? _buildLoadingShimmer() : _buildProfileContent(height, width),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: themedata.isdark ? Colors.grey[800]! : Colors.grey[300]!,
      highlightColor: themedata.isdark ? Colors.grey[700]! : Colors.grey[100]!,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Center(
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.white,
              ),
            ),
            SizedBox(height: 16),
            Container(
              width: 200,
              height: 24,
              color: Colors.white,
            ),
            SizedBox(height: 32),
            ...List.generate(5, (index) => Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Container(
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildProfileContent(double height, double width) {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          _buildProfileHeader(height),
          SizedBox(height: 24),
          _buildEditProfileButton(height, width),
          SizedBox(height: 24),
          _buildProfileOptions(height, width),
          SizedBox(height: 24),
          _buildDeleteAccountOption(),
        ],
      ),
    );
  }

  Widget _buildProfileHeader(double height) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.bottomRight,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.blue.shade200,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: _profileImage != null
                    ? Image.file(_profileImage!, fit: BoxFit.cover)
                    : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                        ? Image.network(_profileImageUrl!, fit: BoxFit.cover)
                        : Icon(Icons.person, size: 60, color: Colors.grey),
              ),
            ),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue[800],
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: themedata.isdark ? Colors.grey[800]! : Colors.white,
                    width: 2,
                  ),
                ),
                child: Icon(Icons.camera_alt, color: Colors.white, size: 20),
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Text(
          userName.tr,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: themedata.isdark ? Colors.white : Colors.black,
          ),
        ),
        SizedBox(height: 4),
      ],
    );
  }

  Widget _buildEditProfileButton(double height, double width) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => Get.to(() => EditProfileScreen()),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue[800],
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          "Edit Profile".tr,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildProfileOptions(double height, double width) {
    return Container(
      decoration: BoxDecoration(
        color: themedata.isdark ? Colors.grey[800] : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          if (!themedata.isdark)
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        children: [
          _buildProfileOption(
            icon: Icons.person,
            title: "My Profile".tr,
            onTap: () => Get.to(() => UserProfileScreen()),
          ),
          _buildDivider(),
          // _buildProfileOption(
          //   icon: Icons.lock,
          //   title: "Change Password".tr,
          //   onTap: () => Get.to(() => ForgotPasswordScreen()),
          // ),
          _buildDivider(),
          _buildProfileOption(
            icon: Icons.privacy_tip,
            title: "Privacy & Policy".tr,
            onTap: () => Get.to(() => PrivacyPolicyScreen()),
          ),
          _buildDivider(),
          _buildProfileOption(
            icon: Icons.logout,
            title: "Log out".tr,
            titleColor: Colors.red,
            iconColor: Colors.red,
            onTap: () => onbackpressed(),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileOption({
    required IconData icon,
    required String title,
    Color? iconColor,
    Color? titleColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (iconColor ?? Colors.blue[800])!.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          icon,
          color: iconColor ?? Colors.blue[800],
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: titleColor ?? (themedata.isdark ? Colors.white : Colors.black),
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: Icon(
        Icons.arrow_forward_ios,
        size: 16,
        color: themedata.isdark ? Colors.grey[400] : Colors.grey[600],
      ),
      onTap: onTap,
    );
  }

  Widget _buildDivider() {
    return Divider(
      height: 1,
      indent: 72,
      endIndent: 16,
      color: themedata.isdark ? Colors.grey[700] : Colors.grey[200],
    );
  }

  Widget _buildDeleteAccountOption() {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.delete, color: Colors.red),
      ),
      title: Text(
        "Delete Account".tr,
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
      ),
      onTap: _confirmDeleteUser,
    );
  }

Future<bool> onbackpressed() async {
  return await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Center(
        child: Text("QCleaner".tr,
            textAlign: TextAlign.end,
            style: lsemiBold.copyWith(fontSize: 18)),
      ),
      content: Text(
        "Are You sure to logout from this app".tr,
        style: lregular.copyWith(fontSize: 12),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actions: [
        ElevatedButton(
          onPressed: () async {
            final authController = Get.find<AuthController>();
            await authController.logout();
            Navigator.of(context).pop(true); // ✅ return true
            Get.offAll(() => const LoginScreen());
          },
          style: ElevatedButton.styleFrom(
              backgroundColor: AttendanceColor.primary),
          child: Text("Yes".tr,
              style: lregular.copyWith(
                  color: AttendanceColor.white, fontSize: 13)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: AttendanceColor.primary),
          onPressed: () {
            Navigator.of(context).pop(false); // ✅ return false
          },
          child: Text(
            "No".tr,
            style: lregular.copyWith(
                color: AttendanceColor.white, fontSize: 13),
          ),
        ),
      ],
    ),
  ).then((value) => value ?? false); // ✅ fallback to false if null
}

}