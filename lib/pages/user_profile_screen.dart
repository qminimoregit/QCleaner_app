import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({Key? key}) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final authController = Get.find<AuthController>();
  bool _isLoading = true;
  Map<String, dynamic>? _profile;
  String? _role;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() => _isLoading = true);
    try {
      final response = await authController.getContractorProfile();
      if (response['success'] == true && response['profile'] != null) {
        setState(() {
          _profile = response['profile'];
          _role = response['role'] ?? _profile?['role'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _profile = null;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _profile = null;
        _isLoading = false;
      });
      Get.snackbar('Error', 'Connection failed');
    }
  }

  // Helper for both List or String
  String? listOrStringToText(dynamic value) {
    if (value == null) return null;
    if (value is List) {
      return value.map((e) {
        if (e is Map && e['company_name'] != null) return e['company_name'].toString();
        return e.toString();
      }).join(', ');
    }
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  Widget _buildInfoRow(String label, String? value, {bool isList = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Text('$label: ', style: lmedium.copyWith(fontSize: 16, color: AttendanceColor.grey)),
          Expanded(
            child: value != null
                ? (isList
                    ? Text(value, style: lmedium.copyWith(fontSize: 16, color: Colors.blue.shade700))
                    : Text(value, style: lmedium.copyWith(fontSize: 16)))
                : Text('Not provided', style: lmedium.copyWith(fontSize: 16, color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentItem(String label, String? url) {
    if (url == null) return SizedBox.shrink();
    final isImage = url.endsWith('.jpg') ||
        url.endsWith('.jpeg') ||
        url.endsWith('.png') ||
        url.endsWith('.webp');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.insert_drive_file, color: AttendanceColor.primary),
          SizedBox(width: 10),
          Expanded(child: Text(label, style: lmedium.copyWith(fontSize: 16))),
          if (isImage)
            GestureDetector(
              onTap: () => showDialog(
                context: context,
                builder: (context) => Dialog(
                  child: InteractiveViewer(child: Image.network(url)),
                ),
              ),
              child: Icon(Icons.image, color: Colors.green.shade700),
            ),
        ],
      ),
    );
  }

  Widget _profileImage() {
    final url = _profile?['profile_picture'];
    if (url == null) return CircleAvatar(radius: 40, backgroundColor: AttendanceColor.grey);
    return CircleAvatar(radius: 45, backgroundImage: NetworkImage(url));
  }

  Widget _roleChip() {
    if (_role == null) return SizedBox.shrink();
    Color bg = _role == 'subcontractor'
        ? Colors.orange.shade700
        : _role == 'contractor'
            ? Colors.blue
            : Colors.grey.shade600;
    return Chip(
      label: Text(
        _role!.capitalizeFirst ?? '',
        style: lsemiBold.copyWith(color: Colors.white, fontSize: 13),
      ),
      backgroundColor: bg,
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('My Profile', style: lsemiBold.copyWith(fontSize: 20)),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : (_profile == null || _profile!.isEmpty
              ? Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.info_outline, color: Colors.grey, size: 64),
                        SizedBox(height: 20),
                        Text(
                          'No profile found!',
                          style: lsemiBold.copyWith(fontSize: 22),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'It looks like your profile information is missing or incomplete.\n'
                          'Please contact your administrator to complete your onboarding.',
                          style: lmedium.copyWith(fontSize: 16, color: Colors.grey[600]),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    children: [
                      SizedBox(height: 16),
                      _profileImage(),
                      SizedBox(height: 12),
                      Text(_profile?['name'] ?? 'User',
                          style: lsemiBold.copyWith(fontSize: 22)),
                      Text(_profile?['email'] ?? '',
                          style: lmedium.copyWith(color: AttendanceColor.grey)),
                      Text(_profile?['phone'] ?? '',
                          style: lmedium.copyWith(color: AttendanceColor.grey)),
                      if (_roleChip() != null) ...[
                        SizedBox(height: 8),
                        _roleChip(),
                      ],
                      SizedBox(height: 22),

                      // Section: Tax & Business
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Tax & Business Information',
                                  style: lsemiBold.copyWith(fontSize: 18)),
                              Divider(height: 20),
                              _buildInfoRow(
                                  'Companies',
                                  (_profile?['companies'] as List?)
                                      ?.map((c) => c['company_name'])
                                      .join(', ')),
                              _buildInfoRow(
                                  'Skills',
                                  listOrStringToText(_profile?['skills']),
                                  isList: true),
                              _buildInfoRow('TFN', _profile?['tfn']),
                              _buildDocumentItem('TFN Proof', _profile?['tfn_proof']),
                              _buildInfoRow('ABN', _profile?['abn']),
                              _buildDocumentItem('ABN Proof', _profile?['abn_proof']),
                              _buildInfoRow(
                                  'GST Registered', _profile?['gst_registered']),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 18),

                      // Section: Bank Information
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Bank Information',
                                  style: lsemiBold.copyWith(fontSize: 18)),
                              Divider(height: 20),
                              _buildInfoRow('Bank Name', _profile?['bank_name']),
                              _buildInfoRow('BSB', _profile?['bsb']),
                              _buildInfoRow(
                                  'Account Number', _profile?['account_number']),
                              _buildDocumentItem(
                                  'Account Proof', _profile?['account_proof']),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 18),

                      // Section: Legal & Identity Verification
                      Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Legal & Identity Verification',
                                  style: lsemiBold.copyWith(fontSize: 18)),
                              Divider(height: 20),
                              _buildDocumentItem(
                                  'Police Check', _profile?['police_check_document']),
                              _buildDocumentItem(
                                  'Passport', _profile?['passport_document']),
                              _buildDocumentItem(
                                  'Visa Grant', _profile?['visa_grant_document']),
                              _buildDocumentItem(
                                  'Driving License Front', _profile?['identity_front']),
                              _buildDocumentItem(
                                  'Driving License Back', _profile?['identity_back']),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 30),

                      // TODO: Add edit profile, change password, etc. as needed
                    ],
                  ),
                )),
    );
  }
}
