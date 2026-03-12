import 'package:employee/attendance_gloabelclass/attendance_color.dart';
import 'package:employee/attendance_gloabelclass/attendance_fontstyle.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:employee/pages/job_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class JobListScreen extends StatefulWidget {
  final String jobType; // e.g. "adhoc", "periodic", "jobrequest"
  final String userRole; // "contractor" or "subcontractor"
  const JobListScreen({required this.jobType, required this.userRole, Key? key}) : super(key: key);

  @override
  State<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends State<JobListScreen> {
  final themedata = Get.find<AttendanceThemecontroler>();
  List jobs = [];
  bool isLoading = true;
  bool hasError = false;

  @override
  void initState() {
    super.initState();
    fetchJobs();
  }

  Future<void> fetchJobs() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    try {
      final AuthController authController = Get.find<AuthController>();
      final headers = await authController.getAuthHeaders();
      final String userRole = widget.userRole.toLowerCase();

      // Choose endpoint based on role
      late Uri uri;
      if (userRole == 'subcontractor') {
        // Get ALL jobs assigned to this subcontractor
        uri = Uri.parse('https://clean.qldqualityclean.com.au/api/subcontractor/jobs');
      } else {
        // For contractor, you may still want to filter by job type
        uri = Uri.parse('https://clean.qldqualityclean.com.au/api/contractor/jobs?type=${widget.jobType}');
      }

      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);
        print('API returned: $data');
        // For subcontractor endpoint, jobs are in data['data']['jobs']
        final jobsList = (data['data'] != null && data['data']['jobs'] is List)
            ? data['data']['jobs']
            : [];
        // If you want to filter by type for subcontractors, you can:
        final filtered = userRole == 'subcontractor'
            ? jobsList.where((j) => (widget.jobType.isEmpty || j['type'] == widget.jobType)).toList()
            : jobsList;

        setState(() {
          jobs = filtered;
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
          hasError = true;
        });
      }
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
      });
      print('Error fetching jobs: $e');
    }
  }

  Color _getStatusColor(String status) {
    switch (status?.toLowerCase()) {
      case 'completed':
        return AttendanceColor.green;
      case 'in progress':
        return AttendanceColor.primary;
      case 'pending':
        return AttendanceColor.orange;
      default:
        return themedata.isdark ? Colors.white70 : Colors.black54;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final height = size.height;
    final width = size.width;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${widget.jobType.isNotEmpty ? widget.jobType.toUpperCase() : "ASSIGNED"} JOBS',
          style: lsemiBold.copyWith(fontSize: 18),
        ),
        surfaceTintColor: themedata.isdark
            ? AttendanceColor.black
            : AttendanceColor.bgcolor,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: fetchJobs,
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : hasError
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 48,
                        color: AttendanceColor.orange,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Failed to load jobs',
                        style: lregular.copyWith(fontSize: 16),
                      ),
                      SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: fetchJobs,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AttendanceColor.primary,
                          foregroundColor: Colors.white,
                        ),
                        child: Text('Retry'),
                      ),
                    ],
                  ),
                )
              : jobs.isEmpty
                  ? Center(
                child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: themedata.isdark
                                  ? Colors.white.withOpacity(0.1)
                                  : Colors.grey.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.work_outline,
                              size: 64,
                              color: themedata.isdark
                                  ? Colors.white24
                                  : Colors.black26,
                            ),
                          ),
                          SizedBox(height: 24),
                          Text(
                            'No jobs available',
                            style: lbold.copyWith(fontSize: 18),
                          ),
                          SizedBox(height: 8),
                          Text(
                            widget.jobType.isEmpty
                                ? 'No jobs found at the moment'
                                : 'No ${widget.jobType.toLowerCase()} jobs available right now',
                            style: lregular.copyWith(
                              fontSize: 14,
                              color: AttendanceColor.textgray,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: 16),
                          TextButton.icon(
                            onPressed: fetchJobs,
                            icon: Icon(Icons.refresh),
                            label: Text('Check again'),
                            style: TextButton.styleFrom(
                              foregroundColor: AttendanceColor.primary,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: fetchJobs,
                      child: ListView.separated(
                        padding: EdgeInsets.all(width / 24),
                        itemCount: jobs.length,
                        separatorBuilder: (context, index) => SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final job = jobs[index];
                          return Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            color: themedata.isdark
                                ? AttendanceColor.lightblack
                                : AttendanceColor.white,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => JobDetailScreen(
                                    jobType: job['type'] ?? widget.jobType, // Use correct type from API for subcontractors
                                    job: job,
                                    onActionDone: fetchJobs,
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            job['description'] ?? 'No Description',
                                            style: lbold.copyWith(fontSize: 16),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        Container(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 4,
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
                                    // if (job['work_order_number'] != null)
                                    //   Row(
                                    //     children: [
                                    //       Icon(
                                    //         Icons.confirmation_number,
                                    //         size: 16,
                                    //         color: AttendanceColor.textgray,
                                    //       ),
                                    //       SizedBox(width: 4),
                                    //       Text(
                                    //         'Work Order: ${job['work_order_number']}',
                                    //         style: lregular.copyWith(
                                    //           fontSize: 14,
                                    //           color: AttendanceColor.textgray,
                                    //         ),
                                    //       ),
                                    //     ],
                                    //   ),
                                    // if (job['location'] != null) ...[
                                    //   SizedBox(height: 4),
                                    //   Row(
                                    //     children: [
                                    //       Icon(
                                    //         Icons.location_on,
                                    //         size: 16,
                                    //         color: AttendanceColor.textgray,
                                    //       ),
                                    //       SizedBox(width: 4),
                                    //       Text(
                                    //         job['location'],
                                    //         style: lregular.copyWith(
                                    //           fontSize: 14,
                                    //           color: AttendanceColor.textgray,
                                    //         ),
                                    //       ),
                                    //     ],
                                    //   ),
                                    // ],
                                    if (job['preferred_date_time'] != null) ...[
                                      SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today,
                                            size: 16,
                                            color: AttendanceColor.textgray,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            job['preferred_date_time'],
                                            style: lregular.copyWith(
                                              fontSize: 14,
                                              color: AttendanceColor.textgray,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
