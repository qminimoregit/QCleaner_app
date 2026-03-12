import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/auth/login_screen.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class AttendanceSignup extends StatefulWidget {
  const AttendanceSignup({Key? key}) : super(key: key);

  @override
  State<AttendanceSignup> createState() => _AttendanceSignupState();
}

class _AttendanceSignupState extends State<AttendanceSignup> with SingleTickerProviderStateMixin {
  // Text Controllers...
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final TextEditingController _dobController = TextEditingController();
  final TextEditingController _suburbController = TextEditingController();
  final TextEditingController _postalcodeController = TextEditingController();
  final TextEditingController _tfnController = TextEditingController();
  final TextEditingController _abnController = TextEditingController();
  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _bsbController = TextEditingController();
  final TextEditingController _accountNumberController = TextEditingController();

  // File Pickers...
  PlatformFile? _tfnProofFile, _abnProofFile, _accountProofFile, _policeCheckFile, _passportFile, _visaGrantFile, _idFrontFile, _idBackFile, _profilePicFile;

  // State and Skills
  List<int> _selectedStates = [];
  List<String> _selectedSkills = [];
  String? _gstRegistered = "No";

  // UI State
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _errorMessage = '';
  final themedata = Get.put(AttendanceThemecontroler());

  // Tab Controller
  late TabController _tabController;
  int _currentTabIndex = 0;

  // Dynamic States (API)
  List<Map<String, dynamic>> _states = [];
  bool _statesLoading = false;
  String? _statesError;
  bool _showPassword = false;
  bool _showConfirmPassword = false;
   
   
  // Skills (static)
  final List<String> _skills = [
    "Bond Cleaning", "Window Cleaning", "Carpet Cleaning", "Tile Cleaning"
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _currentTabIndex = _tabController.index;
      });
    });
    _fetchStates();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _dobController.dispose();
    _suburbController.dispose();
    _postalcodeController.dispose();
    _tfnController.dispose();
    _abnController.dispose();
    _bankNameController.dispose();
    _bsbController.dispose();
    _accountNumberController.dispose();
    super.dispose();
  }

  Future<void> _fetchStates() async {
    setState(() {
      _statesLoading = true;
      _statesError = null;
      _states = [];
    });
    try {
      final response = await http.get(Uri.parse('https://clean.qldqualityclean.com.au/api/states'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] is List) {
          setState(() {
            _states = (data['data'] as List).map<Map<String, dynamic>>((e) => {
              'id': e['id'],
              'name': e['name'],
              // Optionally, 'map_image_url': e['map_image_url'],
            }).toList();
          });
        } else {
          setState(() => _statesError = "Failed to fetch states.");
        }
      } else {
        setState(() => _statesError = "Failed to fetch states (${response.statusCode}).");
      }
    } catch (e) {
      setState(() => _statesError = "Error fetching states: $e");
    } finally {
      setState(() => _statesLoading = false);
    }
  }

Future<void> _pickFile(String type) async {
  if (type == 'profile_pic') {
    // Show dialog: Take selfie or pick from gallery
    final option = await showModalBottomSheet<String>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take a Selfie'),
              onTap: () => Navigator.pop(context, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo),
              title: const Text('Pick from Gallery'),
              onTap: () => Navigator.pop(context, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(context, null),
            ),
          ],
        ),
      ),
    );

    if (option == 'camera' || option == 'gallery') {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: option == 'camera' ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 85, // compress
      );
      if (pickedFile != null) {
        setState(() {
          _profilePicFile = PlatformFile(
            name: pickedFile.name,
            path: pickedFile.path,
            size: File(pickedFile.path).lengthSync(),
          );
        });
      }
    }
    // else: cancelled
  } else {
    // All other files: allow images or PDF
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() {
        switch (type) {
          case 'tfn_proof': _tfnProofFile = result.files.first; break;
          case 'abn_proof': _abnProofFile = result.files.first; break;
          case 'account_proof': _accountProofFile = result.files.first; break;
          case 'police_check': _policeCheckFile = result.files.first; break;
          case 'passport': _passportFile = result.files.first; break;
          case 'visa_grant': _visaGrantFile = result.files.first; break;
          case 'id_front': _idFrontFile = result.files.first; break;
          case 'id_back': _idBackFile = result.files.first; break;
        }
      });
    }
  }
}

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(1990),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _dobController.text = "${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}";
      });
    }
  }

Future<void> _handleRegister() async {
  if (!_formKey.currentState!.validate()) return;
  setState(() { _isLoading = true; _errorMessage = ''; });
  try {
    var uri = Uri.parse('https://clean.qldqualityclean.com.au/api/contractor/register');
    var request = http.MultipartRequest('POST', uri);
    request.headers['Accept'] = 'application/json';

    // Add text fields
    request.fields.addAll({
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'phone': _phoneController.text.trim(),
      'password': _passwordController.text,
      'dob': _dobController.text,
      'suburb': _suburbController.text,
      'postalcode': _postalcodeController.text,
      'tfn': _tfnController.text,
      'abn': _abnController.text,
      'gst_registered': _gstRegistered ?? 'No',
      'bank_name': _bankNameController.text,
      'bsb': _bsbController.text,
      'account_number': _accountNumberController.text,
    });

    // FIX: Add states array properly
    for (int i = 0; i < _selectedStates.length; i++) {
      request.fields['states[$i]'] = _selectedStates[i].toString();
    }

    // FIX: Add skills array properly  
    for (int i = 0; i < _selectedSkills.length; i++) {
      request.fields['skills[$i]'] = _selectedSkills[i].toString();
    }

    // Add file fields
    Future<void> addFile(PlatformFile? file, String field) async {
      if (file != null && file.path != null) {
        request.files.add(await http.MultipartFile.fromPath(field, file.path!));
      }
    }
    await addFile(_tfnProofFile, 'tfn_proof');
    await addFile(_abnProofFile, 'abn_proof');
    await addFile(_accountProofFile, 'account_proof');
    await addFile(_policeCheckFile, 'police_check_document');
    await addFile(_passportFile, 'passport_document');
    await addFile(_visaGrantFile, 'visa_grant_document');
    await addFile(_idFrontFile, 'identity_front');
    await addFile(_idBackFile, 'identity_back');
    await addFile(_profilePicFile, 'profile_picture');

    final streamedResponse = await request.send();
    final responseBody = await streamedResponse.stream.bytesToString();
    final decoded = jsonDecode(responseBody);

    if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
      Get.snackbar(
        'Registration Successful',
        'Your account has been created. Please login.',
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
      await Future.delayed(const Duration(seconds: 2));
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
    } else {
      setState(() {
        _errorMessage = decoded['message'] ?? (decoded['errors'] != null ? decoded['errors'].values.first.first.toString() : 'Registration failed (${streamedResponse.statusCode})');
      });
    }
  } catch (e) {
    setState(() => _errorMessage = 'Error: ${e.toString()}');
  } finally {
    setState(() => _isLoading = false);
  }
}

  bool _validateCurrentTab() {
    switch (_currentTabIndex) {
      case 0:
        return _nameController.text.isNotEmpty &&
               _emailController.text.isNotEmpty &&
               _phoneController.text.isNotEmpty &&
               _passwordController.text.isNotEmpty &&
               _confirmPasswordController.text.isNotEmpty &&
               _passwordController.text == _confirmPasswordController.text;
      case 1:
        return _dobController.text.isNotEmpty &&
               _suburbController.text.isNotEmpty &&
               _postalcodeController.text.isNotEmpty &&
               _selectedStates.isNotEmpty &&
               _selectedSkills.isNotEmpty;
      case 2:
        return _tfnController.text.isNotEmpty &&
               _gstRegistered != null;
      case 3:
        return _bankNameController.text.isNotEmpty &&
               _bsbController.text.isNotEmpty &&
               _accountNumberController.text.isNotEmpty;
      default:
        return false;
    }
  }

  void _nextTab() {
    if (_validateCurrentTab()) {
      if (_currentTabIndex < _tabController.length - 1) {
        _tabController.animateTo(_currentTabIndex + 1);
      }
    } else {
      Get.snackbar(
        'Incomplete Information',
        'Please fill all required fields in this section',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  void _previousTab() {
    if (_currentTabIndex > 0) {
      _tabController.animateTo(_currentTabIndex - 1);
    }
  }

  

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Contractor Registration", style: TextStyle(color: Colors.white)),
        backgroundColor: AttendanceColor.primary,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: "Basic Info", icon: Icon(Icons.person, size: 20)),
            Tab(text: "Location", icon: Icon(Icons.location_on, size: 20)),
            Tab(text: "Tax Info", icon: Icon(Icons.receipt, size: 20)),
            Tab(text: "Bank Details", icon: Icon(Icons.account_balance, size: 20)),
          ],
        ),
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Basic Information
                _buildBasicInfoTab(size),
                // Tab 2: Location and Skills (UPDATED)
                _buildLocationTab(size),
                // Tab 3: Tax Information
                _buildTaxInfoTab(size),
                // Tab 4: Bank Details
                _buildBankDetailsTab(size),
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(
                child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Colors.white)),
              ),
            ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (_currentTabIndex > 0)
              ElevatedButton(
                onPressed: _previousTab,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text("Back", style: TextStyle(color: Colors.white)),
              ),
            if (_currentTabIndex < _tabController.length - 1)
              ElevatedButton(
                onPressed: _nextTab,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AttendanceColor.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text("Next", style: TextStyle(color: Colors.white)),
              ),
            if (_currentTabIndex == _tabController.length - 1)
              ElevatedButton(
                onPressed: _handleRegister,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AttendanceColor.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text("Register", style: TextStyle(color: Colors.white)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBasicInfoTab(Size size) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: size.width / 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Personal Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildModernInputField("Full Name", _nameController, validator: (v) => v == null || v.isEmpty ? "Enter your name" : null),
          _buildModernInputField("Email", _emailController, keyboardType: TextInputType.emailAddress, validator: (v) {
            if (v == null || v.isEmpty) return "Enter your email";
            if (!v.contains("@")) return "Invalid email";
            return null;
          }),
          _buildModernInputField("Phone", _phoneController, keyboardType: TextInputType.phone, textInputAction: TextInputAction.done, validator: (v) => v == null || v.isEmpty ? "Enter your phone" : null),
          Row(
            children: [
              Expanded(
                child: _buildModernInputField("Password", _passwordController, obscureText: !_showPassword, 
                suffixIcon: IconButton(
                  icon: Icon(
                  _showPassword ? Icons.visibility : Icons.visibility_off,
                  color: Colors.grey,
                 ),
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                ),
                 validator: (v) {
                  if (v == null || v.isEmpty) return "Enter password";
                  if (v.length < 8) return "Password must be 8+ chars";
                  return null;
                }),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildModernInputField("Confirm Password", _confirmPasswordController, obscureText: !_showConfirmPassword,
                suffixIcon: IconButton(
    icon: Icon(
      _showConfirmPassword ? Icons.visibility : Icons.visibility_off,
      color: Colors.grey,
    ),
    onPressed: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
  ),
                 validator: (v) => v != _passwordController.text ? "Passwords do not match" : null),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text("Profile Picture", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _buildFileUploadCard("Upload Profile Picture", _profilePicFile, () => _pickFile('profile_pic')),
        ],
      ),
    );
  }

  Widget _buildLocationTab(Size size) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: size.width / 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Location Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildModernInputField("Date of Birth", _dobController, readOnly: true, onTap: () => _selectDate(context), validator: (v) => v == null || v.isEmpty ? "Select DOB" : null),
          _buildModernInputField("Suburb", _suburbController, validator: (v) => v == null || v.isEmpty ? "Enter suburb" : null),
          _buildModernInputField("Postal Code", _postalcodeController, keyboardType: TextInputType.number, textInputAction: TextInputAction.done,validator: (v) => v == null || v.isEmpty ? "Enter postal code" : null),

          const SizedBox(height: 16),
          const Text("States You Work In", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          if (_statesLoading)
            const Center(child: CircularProgressIndicator())
          else if (_statesError != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_statesError!, style: const TextStyle(color: Colors.red)),
            )
          else if (_states.isEmpty)
            const Text("No states available.", style: TextStyle(color: Colors.grey))
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _states.map((s) {
                return FilterChip(
                  label: Text(s['name']),
                  selected: _selectedStates.contains(s['id']),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) _selectedStates.add(s['id']);
                      else _selectedStates.remove(s['id']);
                    });
                  },
                  selectedColor: AttendanceColor.primary.withOpacity(0.2),
                  checkmarkColor: AttendanceColor.primary,
                  labelStyle: TextStyle(
                    color: _selectedStates.contains(s['id']) ? AttendanceColor.primary : Colors.grey[700],
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: _selectedStates.contains(s['id']) ? AttendanceColor.primary : Colors.grey[300]!,
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 16),
          const Text("Your Skills", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _skills.map((s) {
              return FilterChip(
                label: Text(s),
                selected: _selectedSkills.contains(s),
                onSelected: (selected) {
                  setState(() {
                    if (selected) _selectedSkills.add(s);
                    else _selectedSkills.remove(s);
                  });
                },
                selectedColor: AttendanceColor.primary.withOpacity(0.2),
                checkmarkColor: AttendanceColor.primary,
                labelStyle: TextStyle(
                  color: _selectedSkills.contains(s) ? AttendanceColor.primary : Colors.grey[700],
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(
                    color: _selectedSkills.contains(s) ? AttendanceColor.primary : Colors.grey[300]!,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTaxInfoTab(Size size) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: size.width / 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Tax Information", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildModernInputField("TFN", _tfnController, validator: (v) => v == null || v.isEmpty ? "Enter TFN" : null),
          const SizedBox(height: 8),
          _buildFileUploadCard("Upload TFN Proof", _tfnProofFile, () => _pickFile('tfn_proof')),
          const SizedBox(height: 16),
          _buildModernInputField("ABN", _abnController),
          const SizedBox(height: 8),
          _buildFileUploadCard("Upload ABN Proof", _abnProofFile, () => _pickFile('abn_proof')),
          
          const SizedBox(height: 16),
          const Text("GST Registered?", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ListTile(
                  title: const Text("Yes"),
                  leading: Radio<String>(
                    value: "Yes",
                    groupValue: _gstRegistered,
                    onChanged: (String? value) {
                      setState(() {
                        _gstRegistered = value;
                      });
                    },
                    activeColor: AttendanceColor.primary,
                  ),
                ),
              ),
              Expanded(
                child: ListTile(
                  title: const Text("No"),
                  leading: Radio<String>(
                    value: "No",
                    groupValue: _gstRegistered,
                    onChanged: (String? value) {
                      setState(() {
                        _gstRegistered = value;
                      });
                    },
                    activeColor: AttendanceColor.primary,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          const Text("Identification Documents", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildFileUploadCard("ID Front", _idFrontFile, () => _pickFile('id_front')),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildFileUploadCard("ID Back", _idBackFile, () => _pickFile('id_back')),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildFileUploadCard("Passport", _passportFile, () => _pickFile('passport')),
          const SizedBox(height: 16),
          _buildFileUploadCard("Visa Grant", _visaGrantFile, () => _pickFile('visa_grant')),
          const SizedBox(height: 16),
          _buildFileUploadCard("Police Check", _policeCheckFile, () => _pickFile('police_check')),
        ],
      ),
    );
  }

  Widget _buildBankDetailsTab(Size size) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: size.width / 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Bank Details", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          _buildModernInputField("Bank Name", _bankNameController, validator: (v) => v == null || v.isEmpty ? "Enter bank name" : null),
          _buildModernInputField("BSB", _bsbController, keyboardType: TextInputType.number,textInputAction: TextInputAction.done, validator: (v) => v == null || v.isEmpty ? "Enter BSB" : null),
          _buildModernInputField("Account Number", _accountNumberController, keyboardType: TextInputType.number, textInputAction: TextInputAction.done, validator: (v) => v == null || v.isEmpty ? "Enter account number" : null),
          const SizedBox(height: 16),
          _buildFileUploadCard("Account Proof", _accountProofFile, () => _pickFile('account_proof')),
          
          if (_errorMessage.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red[50],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error, color: Colors.red),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_errorMessage, style: const TextStyle(color: Colors.red))),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildModernInputField(String label, TextEditingController controller,
      {TextInputType keyboardType = TextInputType.text,
      TextInputAction textInputAction = TextInputAction.done,
      bool obscureText = false,
      bool readOnly = false,
      Widget? suffixIcon, 
      VoidCallback? onTap,
      String? Function(String?)? validator}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: obscureText,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Colors.grey),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.grey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: const BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: AttendanceColor.primary),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }

  Widget _buildFileUploadCard(String label, PlatformFile? file, VoidCallback onPressed) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: Colors.grey[300]!, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(Icons.cloud_upload, size: 40, color: AttendanceColor.primary),
              const SizedBox(height: 8),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(height: 4),
              Text(
                file?.name ?? "No file selected",
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}