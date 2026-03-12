import 'dart:io';
import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:file_picker/file_picker.dart';
import 'dart:convert';
import 'package:open_file/open_file.dart';

class JobDetailScreen extends StatefulWidget {
  final String jobType;
  final Map job;
  final VoidCallback onActionDone;

  const JobDetailScreen({
    required this.jobType,
    required this.job,
    required this.onActionDone,
    Key? key,
  }) : super(key: key);

  @override
  State<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends State<JobDetailScreen> {
  final themedata = Get.find<AttendanceThemecontroler>();
  bool actionLoading = false;
  bool uploadingQuotation = false;
  String? quotationError;
  File? selectedQuotationFile;
  String? uploadedQuotationUrl;
  late Map _job;

  @override
  void initState() {
    super.initState();
    _job = Map.from(widget.job);
    uploadedQuotationUrl = _job['quotation_url'] ?? _job['quotation_path'];
  }

  Future<void> _refreshJob() async {
    final AuthController authController = Get.find<AuthController>();
    final headers = await authController.getAuthHeaders();
    final url =
        'https://clean.qldqualityclean.com.au/api/contractor/jobs/${_job['id']}?type=${widget.jobType}';

    try {
      final response = await http.get(Uri.parse(url), headers: headers);
      if (response.statusCode == 200) {
        final respData = jsonDecode(response.body);
        final data = respData['data'] ?? respData;
        if (respData['success'] == true && (data['job'] ?? data['data']) != null) {
          setState(() {
            _job = (data['job'] ?? data['data']);
            uploadedQuotationUrl = _job['quotation_url'] ?? _job['quotation_path'];
          });
        }
      }
    } catch (e) {
      print('[ERROR] Could not refresh job: $e');
    }
  }

  Future<void> performAction(String action, {Map<String, dynamic>? data}) async {
    setState(() => actionLoading = true);

    final AuthController authController = Get.find<AuthController>();
    final headers = await authController.getAuthHeaders();

    String url = 'https://clean.qldqualityclean.com.au/api/contractor/jobs/${_job['id']}/$action?type=${widget.jobType}';
    http.Response response;

    print('[DEBUG] Performing action: $action');
    print('[DEBUG] URL: $url');
    print('[DEBUG] Headers: $headers');
    print('[DEBUG] Data: ${data ?? "(none)"}');

    try {
      if (data != null) {
        response = await http.post(
          Uri.parse(url),
          headers: headers,
          body: jsonEncode(data),
        );
      } else {
        response = await http.post(
          Uri.parse(url),
          headers: headers,
        );
      }

      print('[DEBUG] Response Code: ${response.statusCode}');
      print('[DEBUG] Response Body: ${response.body}');

      setState(() => actionLoading = false);

      Map<String, dynamic> respData;
      try {
        respData = jsonDecode(response.body);
      } catch (e) {
        respData = {};
      }

      if (response.statusCode == 200 && respData['success'] == true) {
        Get.snackbar(
          'Success', 
          '${action[0].toUpperCase()}${action.substring(1)} completed successfully',
          backgroundColor: AttendanceColor.green,
          colorText: Colors.white,
        );
        widget.onActionDone();
        await _refreshJob();
      } else {
        final msg = respData['message'] ?? response.body;
        Get.snackbar(
          'Error', 
          'Failed: $msg',
          backgroundColor: AttendanceColor.orange,
          colorText: Colors.white,
        );
        print('[ERROR] Failed: $msg');
      }
    } catch (e, stack) {
      setState(() => actionLoading = false);
      Get.snackbar(
        'Exception', 
        'An error occurred: $e',
        backgroundColor: AttendanceColor.orange,
        colorText: Colors.white,
      );
      print('[EXCEPTION] $e');
      print(stack);
    }
  }

  Future<void> _pickQuotationPdf() async {
    setState(() {
      quotationError = null;
      selectedQuotationFile = null;
    });
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.single.path != null) {
        setState(() {
          selectedQuotationFile = File(result.files.single.path!);
        });
      }
    } catch (e) {
      setState(() {
        quotationError = 'File picker error: $e';
      });
    }
  }

  Future<void> _uploadQuotation() async {
    if (selectedQuotationFile == null) {
      setState(() => quotationError = 'Please select a PDF file.');
      return;
    }
    setState(() {
      uploadingQuotation = true;
      quotationError = null;
    });

    final AuthController authController = Get.find<AuthController>();
    final headers = await authController.getAuthHeaders();
    final url = 'https://clean.qldqualityclean.com.au/api/contractor/jobs/${_job['id']}/upload-quotation?type=${widget.jobType}';

    try {
      var request = http.MultipartRequest('POST', Uri.parse(url));
      headers.forEach((k, v) => request.headers[k] = v);
      request.files.add(await http.MultipartFile.fromPath('quotation', selectedQuotationFile!.path));

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      print('[UPLOAD QUOTATION] Code: ${response.statusCode}');
      print('[UPLOAD QUOTATION] Body: ${response.body}');

      final resp = jsonDecode(response.body);
      if ((response.statusCode == 200 || response.statusCode == 201) && resp['success'] == true) {
        setState(() {
          uploadedQuotationUrl = resp['quotation_url'];
          selectedQuotationFile = null;
        });
        Get.snackbar(
          'Quotation Uploaded',
          'The quotation has been uploaded.',
          backgroundColor: AttendanceColor.green,
          colorText: Colors.white,
        );
        await _refreshJob();
      } else {
        setState(() => quotationError = resp['message'] ?? 'Failed to upload quotation.');
      }
    } catch (e) {
      setState(() => quotationError = 'Error: $e');
    } finally {
      setState(() => uploadingQuotation = false);
    }
  }

  void showAssignSubcontractorDialog() async {
    final AuthController authController = Get.find<AuthController>();
    final headers = await authController.getAuthHeaders();

    // Show loading dialog while fetching
    Get.dialog(
      Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/contractor/subcontractors'),
        headers: headers,
      );

      Get.back(); // Dismiss loading dialog

      List<Map<String, dynamic>> subcontractors = [];
      if (response.statusCode == 200) {
        final resp = jsonDecode(response.body);
        if (resp['success'] == true) {
          subcontractors = List<Map<String, dynamic>>.from(resp['subcontractors']);
        }
      }

      if (subcontractors.isEmpty) {
        Get.dialog(
          AlertDialog(
            title: Text(
              'No Subcontractors',
              style: lsemiBold.copyWith(fontSize: 18),
            ),
            content: Text(
              'No subcontractors available to assign.',
              style: lregular.copyWith(fontSize: 14),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'OK',
                  style: lregular.copyWith(color: AttendanceColor.primary),
                ),
              ),
            ],
          ),
        );
        return;
      }

      List<int> selectedIds = [];
      Get.dialog(
        StatefulBuilder(
          builder: (context, setState) => AlertDialog(
            title: Text(
              'Assign Subcontractor',
              style: lsemiBold.copyWith(fontSize: 18),
            ),
            content: Container(
              width: double.maxFinite,
              constraints: BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: subcontractors.length,
                itemBuilder: (context, index) {
                  final sub = subcontractors[index];
                  final isSelected = selectedIds.contains(sub['id']);
                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          selectedIds.add(sub['id']);
                        } else {
                          selectedIds.remove(sub['id']);
                        }
                      });
                    },
                    title: Text(
                      sub['name'] ?? 'Unnamed',
                      style: lregular.copyWith(fontSize: 14),
                    ),
                    secondary: CircleAvatar(
                      backgroundColor: AttendanceColor.lightprimary,
                      child: Text(
                        sub['name']?.substring(0, 1) ?? '?',
                        style: lregular.copyWith(color: AttendanceColor.primary),
                      ),
                    ),
                  );
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: Text(
                  'Cancel',
                  style: lregular.copyWith(color: AttendanceColor.textgray),
                ),
              ),
              ElevatedButton(
                onPressed: selectedIds.isEmpty
                    ? null
                    : () {
                        Get.back();
                        performAction('assign-subcontractor', 
                            data: {'subcontractor_ids': selectedIds});
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AttendanceColor.primary,
                  foregroundColor: Colors.white,
                ),
                child: Text('Assign'),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      Get.back(); // Dismiss loading dialog
      Get.snackbar(
        'Error', 
        'Failed to load subcontractors: $e',
        backgroundColor: AttendanceColor.orange,
        colorText: Colors.white,
      );
    }
  }


  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final width = size.width;
    final job = _job;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'JOB DETAILS',
          style: lsemiBold.copyWith(fontSize: 18),
        ),
        surfaceTintColor: themedata.isdark
            ? AttendanceColor.black
            : AttendanceColor.bgcolor,
      ),
      body: actionLoading
          ? Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshJob,
              child: SingleChildScrollView(
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.all(width / 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      color: themedata.isdark
                          ? AttendanceColor.lightblack
                          : AttendanceColor.white,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'JOB STATUS',
                                  style: lregular.copyWith(
                                    fontSize: 12,
                                    color: AttendanceColor.textgray,
                                  ),
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getStatusColor(job['progress_status'] ?? '')
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    (job['progress_status'] ?? 'Pending').toUpperCase(),
                                    style: lregular.copyWith(
                                      fontSize: 12,
                                      color: _getStatusColor(job['progress_status'] ?? ''),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 8),
                            Text(
                              job['description'] ?? 'No description provided',
                              style: lbold.copyWith(fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: 16),

                    // Job Details Card
                    Card(
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      color: themedata.isdark
                          ? AttendanceColor.lightblack
                          : AttendanceColor.white,
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: _buildJobDetailFields(job),
                      ),
                    ),
                    SizedBox(height: 24),

                    // Action Buttons (same as your original)
                    if (job['progress_status'] == 'Pending' ||
                        job['progress_status'] == 'Accepted')
                      Row(
                        children: [
                          if (job['progress_status'] == 'Pending')
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: Icon(Icons.check_circle, size: 20),
                                label: Text('Accept Job'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AttendanceColor.primary,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: () => performAction('accept'),
                              ),
                            ),
                          if (job['progress_status'] == 'Pending') SizedBox(width: 12),
                          if (job['progress_status'] == 'Pending' ||
                              job['progress_status'] == 'Accepted')
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: Icon(Icons.people, size: 20),
                                label: Text('Assign Subcontractor'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AttendanceColor.teal,
                                  foregroundColor: Colors.white,
                                  padding: EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                onPressed: showAssignSubcontractorDialog,
                              ),
                            ),
                        ],
                      ),
                    if (job['progress_status'] == 'Accepted')
                      SizedBox(height: 12),
                    if (job['progress_status'] == 'Accepted')
                      ElevatedButton.icon(
                        icon: Icon(Icons.done_all, size: 20),
                        label: Text('Mark as Completed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AttendanceColor.green,
                          foregroundColor: Colors.white,
                          minimumSize: Size(double.infinity, 56),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: () => performAction('complete'),
                      ),
                    if (job['progress_status'] == 'Accepted')
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24.0),
                        child: _buildQuotationUploader(),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

    Widget _buildJobDetailFields(Map job) {
    final List<Widget> detailRows = [];

    detailRows.add(_buildDetailRow(Icons.confirmation_number, 'Work Order', job['work_order_number'] ?? 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.description, 'Description', job['description'] ?? 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.location_on, 'Location', job['location'] ?? 'Not specified'));

    detailRows.add(_buildDetailRow(Icons.calendar_today, 'Preferred Date/Time', job['preferred_date_time'] ?? 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.calendar_today_outlined, 'End Date/Time', job['end_date_time'] ?? 'Not specified'));

    detailRows.add(_buildDetailRow(Icons.priority_high, 'Priority', job['priority_level'] ?? 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.verified, 'Progress Status', job['progress_status'] ?? 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.attach_money, 'Total Cost', job['total_cost'] != null ? job['total_cost'].toString() : 'Not specified'));
    detailRows.add(_buildDetailRow(Icons.notes, 'Special Instructions', job['special_instructions'] ?? 'Not specified'));

    // Proof images (before)
    if (job['before_proof'] != null && (job['before_proof'] as List).isNotEmpty) {
      detailRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: _buildProofImages('Before Work Proof', job['before_proof']),
        ),
      );
    }
    // Proof images (after)
    if (job['after_proof'] != null && (job['after_proof'] as List).isNotEmpty) {
      detailRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: _buildProofImages('After Work Proof', job['after_proof']),
        ),
      );
    }

    // Quotation
    if (job['quotation_path'] != null && job['quotation_path'].toString().isNotEmpty) {
      detailRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: _buildQuotationDownload(job['quotation_path']),
        ),
      );
    }

    detailRows.add(_buildDetailRow(Icons.comment, 'Comment', job['comment'] ?? ''));

    // Subcontractors
    if (job['subcontractors'] != null && (job['subcontractors'] as List).isNotEmpty) {
      final subs = job['subcontractors'] as List;
      detailRows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.people, size: 20, color: AttendanceColor.textgray),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Subcontractors',
                      style: lregular.copyWith(fontSize: 12, color: AttendanceColor.textgray),
                    ),
                    SizedBox(height: 4),
                    ...subs.map((s) => Text(
                      '${s['name']} (ID: ${s['id']})',
                      style: lregular.copyWith(fontSize: 14),
                    )),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: detailRows,
    );
  }

    Widget _buildProofImages(String label, List images) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.image, size: 20, color: AttendanceColor.textgray),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: lregular.copyWith(fontSize: 12, color: AttendanceColor.textgray),
              ),
              SizedBox(height: 4),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: images.map<Widget>((img) {
                    String url = img is String
                        ? (img.startsWith('http') ? img : "https://clean.qldqualityclean.com.au/storage/$img")
                        : "";
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: url.isNotEmpty
                        ? InkWell(
                            onTap: () => Get.to(() => Scaffold(
                              appBar: AppBar(),
                              body: Center(child: Image.network(url)),
                            )),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(url, width: 64, height: 64, fit: BoxFit.cover),
                            ),
                          )
                        : SizedBox(),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuotationDownload(String path) {
    final url = path.startsWith('http')
        ? path
        : "https://clean.qldqualityclean.com.au/storage/$path";
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(Icons.picture_as_pdf, size: 20, color: AttendanceColor.textgray),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Quotation',
            style: lregular.copyWith(fontSize: 12, color: AttendanceColor.textgray),
          ),
        ),
        TextButton.icon(
          icon: Icon(Icons.download_rounded, color: AttendanceColor.primary),
          label: Text('Download', style: lregular.copyWith(color: AttendanceColor.primary)),
          onPressed: () => OpenFile.open(url),
        ),
      ],
    );
  }

  Color _getStatusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return AttendanceColor.green;
      case 'accepted':
        return AttendanceColor.primary;
      case 'pending':
        return AttendanceColor.orange;
      default:
        return themedata.isdark ? Colors.white70 : Colors.black54;
    }
  }


  Widget _buildQuotationUploader() {
    // Already uploaded
    if (uploadedQuotationUrl != null && uploadedQuotationUrl!.isNotEmpty) {
      return Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: AttendanceColor.bgcolor,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.picture_as_pdf, color: AttendanceColor.primary, size: 32),
              SizedBox(width: 16),
              Expanded(
                child: Text(
                  'Quotation Uploaded',
                  style: lsemiBold.copyWith(fontSize: 16),
                ),
              ),
              IconButton(
                icon: Icon(Icons.download_rounded, color: AttendanceColor.primary),
                onPressed: () {
                  // Try to open the file in browser or PDF reader
                  OpenFile.open(uploadedQuotationUrl!);
                },
              ),
            ],
          ),
        ),
      );
    }

    // Not uploaded yet
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: AttendanceColor.bgcolor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Icon(Icons.upload_file, color: AttendanceColor.primary, size: 32),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Upload Quotation (PDF)',
                    style: lsemiBold.copyWith(fontSize: 16),
                  ),
                ),
              ],
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              icon: Icon(Icons.attach_file),
              label: Text(selectedQuotationFile == null
                  ? 'Select PDF'
                  : selectedQuotationFile!.path.split('/').last),
              style: ElevatedButton.styleFrom(
                backgroundColor: AttendanceColor.primary,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: uploadingQuotation ? null : _pickQuotationPdf,
            ),
            SizedBox(height: 16),
            ElevatedButton.icon(
              icon: Icon(Icons.cloud_upload),
              label: Text('Upload Quotation'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AttendanceColor.green,
                foregroundColor: Colors.white,
                minimumSize: Size(double.infinity, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: uploadingQuotation || selectedQuotationFile == null
                  ? null
                  : _uploadQuotation,
            ),
            if (quotationError != null)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Text(
                  quotationError!,
                  style: TextStyle(color: Colors.red),
                ),
              ),
            if (uploadingQuotation)
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 20,
            color: AttendanceColor.textgray,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: lregular.copyWith(
                    fontSize: 12,
                    color: AttendanceColor.textgray,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: lregular.copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}