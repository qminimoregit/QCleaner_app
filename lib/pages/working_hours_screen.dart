import 'package:employee/auth/login_screen.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shimmer/shimmer.dart';

class WorkingHoursScreen extends StatefulWidget {
  @override
  _WorkingHoursScreenState createState() => _WorkingHoursScreenState();
}

class _WorkingHoursScreenState extends State<WorkingHoursScreen> {
  final AuthController _authController = Get.find<AuthController>();
  List<AssignedJob> _jobs = [];
  bool _isLoading = true;
  String _errorMessage = '';
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _fetchAssignedJobs();
  }

  Future<void> _fetchAssignedJobs() async {
    try {
      if (!mounted) return;
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      if (!_authController.isAuthenticated) {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Session expired. Please login again.';
          _isLoading = false;
        });
        return;
      }

      final headers = await _authController.getAuthHeaders();
      final response = await http.get(
        Uri.parse('https://clean.qldqualityclean.com.au/api/assigned-jobs'),
        headers: headers,
      );

      if (!mounted) return;

      print('[DEBUG] Status: ${response.statusCode}');
      print('[DEBUG] Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data is Map && data['assigned_jobs'] is List) {
          final jobs = (data['assigned_jobs'] as List)
              .map((job) => AssignedJob.fromJson(job))
              .toList();

          if (!mounted) return;
          setState(() {
            _jobs = jobs;
            _isLoading = false;
            _isRefreshing = false;
          });
        } else {
          if (!mounted) return;
          setState(() {
            _errorMessage = 'API format error: ${response.body}';
            _isLoading = false;
          });
        }
      } else if (response.statusCode == 401) {
        await _authController.logout();
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Session expired. Please login again.';
          _isLoading = false;
        });
      } else {
        if (!mounted) return;
        setState(() {
          _errorMessage = 'Failed to load assigned jobs (${response.statusCode}): ${response.body}';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'An error occurred: ${e.toString()}';
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _refreshData() async {
    if (!mounted) return;
    setState(() {
      _isRefreshing = true;
    });
    await _fetchAssignedJobs();
  }

  // Utility: Calculate worked hours from start/end datetime
  String _calcWorkedHours(AssignedJob job) {
    try {
      if (job.preferredDateTime.isNotEmpty &&
          job.endDateTime != null &&
          job.endDateTime!.isNotEmpty) {
        final start = DateTime.parse(job.preferredDateTime).toLocal();
        final end = DateTime.parse(job.endDateTime!).toLocal();
        final diff = end.difference(start);
        final hours = diff.inMinutes / 60.0;
        return hours.toStringAsFixed(2); // E.g., 12.25
      }
    } catch (e) {}
    return '0.00';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('Working Hours', style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 20,
          color: Colors.black,
        )),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: Colors.black),
            onPressed: _isLoading ? null : _refreshData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildContent(),
    );
  }

  Widget _buildContent() {
    if (_isLoading && !_isRefreshing) {
      return _buildLoadingShimmer();
    }

    if (_errorMessage.isNotEmpty) {
      return _buildErrorWidget();
    }

    if (_jobs.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      color: Colors.blue[800],
      child: ListView(
        padding: EdgeInsets.all(16),
        children: [
          _buildSummaryCard(),
          SizedBox(height: 16),
          ..._jobs.map((job) => _buildJobCard(job)).toList(),
        ],
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView(
        padding: EdgeInsets.all(16),
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            margin: EdgeInsets.only(bottom: 16),
          ),
          ...List.generate(3, (index) => Container(
            height: 180,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            margin: EdgeInsets.only(bottom: 16),
          )),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
    final totalHours = _jobs.fold(0.0, (sum, job) {
      final hours = (job.workedHours != '00:00' && job.workedHours != '0')
          ? double.tryParse(job.workedHours) ?? 0
          : double.tryParse(_calcWorkedHours(job)) ?? 0;
      return sum + hours;
    });

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      color: Colors.blue[800],
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Work Summary',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Row(
              children: [
                _buildSummaryItem(
                  icon: Icons.assignment,
                  value: _jobs.length.toString(),
                  label: 'Jobs',
                ),
                SizedBox(width: 16),
                _buildSummaryItem(
                  icon: Icons.timer,
                  value: totalHours.toStringAsFixed(2),
                  label: 'Total Hours',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Row(
      children: [
        Icon(icon, color: Colors.white.withOpacity(0.8), size: 20),
        SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 12,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildJobCard(AssignedJob job) {
    final formattedDate = _formatDateTime(job.preferredDateTime);
    final jobColor = _getJobColor(job.type);
    final icon = _getJobTypeIcon(job.type);

    // Always use calculated hours if workedHours is empty or "00:00"
    String displayHours =
        (job.workedHours != "00:00" && job.workedHours != "0")
            ? job.workedHours
            : _calcWorkedHours(job);

    return Card(
      elevation: 0,
      margin: EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          // Handle job tap if needed
        },
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: jobColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: jobColor, size: 20),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      job.type.toUpperCase(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: jobColor,
                      ),
                    ),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$displayHours hrs',
                      style: TextStyle(
                        color: Colors.blue[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 12),
              if (job.workOrderNumber.isNotEmpty) ...[
                _buildDetailRow(
                  icon: Icons.confirmation_number,
                  text: 'Work Order: ${job.workOrderNumber}',
                ),
                SizedBox(height: 8),
              ],
              if (job.description.isNotEmpty) ...[
                Text(
                  job.description,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[800],
                  ),
                ),
                SizedBox(height: 8),
              ],
              if (job.location.isNotEmpty) ...[
                _buildDetailRow(
                  icon: Icons.location_on,
                  text: job.location,
                ),
                SizedBox(height: 8),
              ],
              if (formattedDate.isNotEmpty) ...[
                _buildDetailRow(
                  icon: Icons.calendar_today,
                  text: formattedDate,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow({required IconData icon, required String text}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey[600]),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[700],
            ),
          ),
        ),
      ],
    );
  }

  String _formatDateTime(String dateTime) {
    if (dateTime.isEmpty) return '';
    try {
      final dt = DateTime.parse(dateTime).toLocal();
      return DateFormat('MMM dd, yyyy – hh:mm a').format(dt);
    } catch (_) {
      return dateTime;
    }
  }

  Color _getJobColor(String type) {
    switch (type.toLowerCase()) {
      case 'adhoc':
        return Colors.orange;
      case 'periodic':
        return Colors.green;
      case 'request':
        return Colors.purple;
      default:
        return Colors.blue;
    }
  }

  IconData _getJobTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'adhoc':
        return Icons.flash_on;
      case 'periodic':
        return Icons.repeat;
      case 'request':
        return Icons.request_page;
      default:
        return Icons.work;
    }
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.red[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline, size: 48, color: Colors.red[400]),
            ),
            SizedBox(height: 24),
            Text(
              'Error Loading Jobs',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red[600],
              ),
            ),
            SizedBox(height: 12),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 24),
            if (_errorMessage.contains('expired'))
              ElevatedButton.icon(
                icon: Icon(Icons.login),
                label: Text('Login Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red[50],
                  foregroundColor: Colors.red[600],
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Get.offAll(() => LoginScreen()),
              )
            else
              ElevatedButton.icon(
                icon: Icon(Icons.refresh),
                label: Text('Try Again'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[50],
                  foregroundColor: Colors.blue[600],
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _fetchAssignedJobs,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.blue[50],
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.work_outline, size: 48, color: Colors.blue[400]),
            ),
            SizedBox(height: 24),
            Text(
              'No Worked Hours',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.blue[600],
              ),
            ),
            SizedBox(height: 12),
            Text(
              'You currently have no worked Hours.\nCheck back later or contact your manager.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 24),
            OutlinedButton.icon(
              icon: Icon(Icons.refresh),
              label: Text('Refresh'),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: Colors.blue),
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _fetchAssignedJobs,
            ),
          ],
        ),
      ),
    );
  }
}

class AssignedJob {
  final String id;
  final String type;
  final String workOrderNumber;
  final String description;
  final String location;
  final String? projectId;
  final String preferredDateTime;
  final String? endDateTime;
  final String workedHours;

  AssignedJob({
    required this.id,
    required this.type,
    required this.workOrderNumber,
    required this.description,
    required this.location,
    this.projectId,
    required this.preferredDateTime,
    this.endDateTime,
    required this.workedHours,
  });

  factory AssignedJob.fromJson(Map<String, dynamic> json) {
    return AssignedJob(
      id: json['id'].toString(),
      type: json['type'] ?? '',
      workOrderNumber: json['work_order_number'] ?? '',
      description: json['description'] ?? '',
      location: json['location'] ?? '',
      projectId: json['project_id']?.toString(),
      preferredDateTime: json['preferred_date_time'] ?? '',
      endDateTime: json['end_date_time'],
      workedHours: json['worked_hours'] ?? '',
    );
  }
}
