import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({Key? key}) : super(key: key);

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final authController = Get.find<AuthController>();
  final Map<String, dynamic> _formData = {};
  bool _isLoading = false;
  bool _isFetching = true;
  String? _fetchError;
  bool _noProfile = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final response = await authController.getContractorProfile();
      if (response['success'] == true && response['profile'] != null && response['profile'].isNotEmpty) {
        setState(() {
          _formData.clear();
          _formData.addAll(Map<String, dynamic>.from(response['profile']));
          _noProfile = false;
        });
      } else {
        _fetchError = null;
        _noProfile = true;
      }
    } catch (e) {
      _fetchError = 'Failed to load profile data';
      _noProfile = false;
    } finally {
      setState(() => _isFetching = false);
    }
  }

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    setState(() => _isLoading = true);

    try {
      // **Don't include companies/skills**
      final Map<String, dynamic> updateData = Map.of(_formData)
        ..remove('companies')
        ..remove('skills');
      final response = await authController.updateProfile(updateData);
      if (response['success'] == true) {
        Get.back();
        Get.snackbar('Success', 'Profile updated successfully');
      } else {
        Get.snackbar('Error', response['message'] ?? 'Failed to update');
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to update profile');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Widget _buildFormField(
    String label,
    String field, {
    bool required = false,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        initialValue: _formData[field]?.toString() ?? '',
        decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          filled: true,
          fillColor: AttendanceColor.lightgrey,
        ),
        keyboardType: keyboardType,
        validator: (value) => required && (value == null || value.trim().isEmpty)
            ? 'This field is required'
            : null,
        onSaved: (value) => _formData[field] = value?.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isFetching) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (_fetchError != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: Center(
          child: Text(_fetchError!, style: TextStyle(color: Colors.red)),
        ),
      );
    }

    if (_noProfile) {
      return Scaffold(
        appBar: AppBar(title: const Text('Edit Profile')),
        body: Center(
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
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Edit Profile', style: lsemiBold.copyWith(fontSize: 20)),
        actions: [
          IconButton(
            icon: Icon(Icons.save, color: AttendanceColor.primary),
            onPressed: _isLoading ? null : _updateProfile,
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildFormField('Full Name', 'name', required: true),
              _buildFormField('Email', 'email', required: true, keyboardType: TextInputType.emailAddress),
              _buildFormField('Phone Number', 'phone', required: true, keyboardType: TextInputType.phone),
              _buildFormField('Date of Birth (YYYY-MM-DD)', 'dob'),
              _buildFormField('Country', 'country'),
              _buildFormField('TFN', 'tfn'),
              _buildFormField('ABN', 'abn'),
              _buildFormField('Bank Name', 'bank_name'),
              _buildFormField('BSB Number', 'bsb'),
              _buildFormField('Account Number', 'account_number'),
              _buildFormField('USI', 'usi'),
              _buildFormField('GST Registered', 'gst_registered'),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isLoading ? null : _updateProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AttendanceColor.primary,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text('Save Changes', style: lmedium.copyWith(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
