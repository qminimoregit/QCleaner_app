import 'dart:convert';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:employee/attendance_theme/attendance_themecontroller.dart';
import 'package:employee/controllers/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:get/get.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';

class ShiftDashboardScreen extends StatefulWidget {
  @override
  _ShiftDashboardScreenState createState() => _ShiftDashboardScreenState();
}

class _ShiftDashboardScreenState extends State<ShiftDashboardScreen> {
  final themedata = Get.put(AttendanceThemecontroler());
  final AuthController _authController = Get.find<AuthController>();
  final String _baseUrl = 'https://clean.qldqualityclean.com.au/api';

  Map<String, dynamic>? _groupedShifts;
  List<dynamic> _weekDays = [];
  String _currentWeekRange = '';
  bool _isLoading = true;
  String? _errorMessage;
  DateTime _currentWeekStart = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
  bool _showEmptyState = false;

  // Add this once!
  late tz.Location brisbane;

  @override
  void initState() {
    super.initState();
    tz.initializeTimeZones();
    brisbane = tz.getLocation('Australia/Brisbane');
    _initializeNotifications();
    _fetchShiftData();
  }

  Future<void> _initializeNotifications() async {
    await AwesomeNotifications().initialize(
      null,
      [
        NotificationChannel(
          channelKey: 'shift_channel',
          channelName: 'Shift Notifications',
          channelDescription: 'Notifications for upcoming shifts',
          importance: NotificationImportance.High,
          defaultColor: Colors.blue,
          ledColor: Colors.blue,
        )
      ],
    );
  }

  Future<void> _scheduleShiftNotifications(Map<String, dynamic> shiftsData) async {
    await AwesomeNotifications().cancelAllSchedules();
    final now = tz.TZDateTime.now(brisbane);

    for (final entry in shiftsData.entries) {
      final dayName = entry.key;
      final dayData = entry.value as Map<String, dynamic>;
      final shifts = dayData['shifts'] as List<dynamic>;

      for (final shift in shifts) {
        if (shift['is_day_off'] == true) continue;
        final startTimeStr = shift['start_time'] as String?;
        final dateStr = shift['date'] as String? ?? dayData['date'] as String?;
        if (startTimeStr != null && dateStr != null) {
          try {
            final shiftStart = _parseToBrisbaneTZ(dateStr, startTimeStr);
            if (shiftStart.isAfter(now)) {
              final notificationTime = shiftStart.subtract(Duration(hours: 1));
              if (notificationTime.isAfter(now)) {
                await AwesomeNotifications().createNotification(
                  content: NotificationContent(
                    id: shift.hashCode,
                    channelKey: 'shift_channel',
                    title: 'Upcoming Shift',
                    body: 'Shift on $dayName at ${_formatBrisbaneTime(dateStr, startTimeStr)}',
                    payload: {'shift_id': shift['id'].toString()},
                  ),
                  schedule: NotificationCalendar.fromDate(
                    date: notificationTime,
                    allowWhileIdle: true,
                  ),
                );
              }
            }
          } catch (e) {
            debugPrint('Error scheduling notification: $e');
          }
        }
      }
    }
  }

  @override
  void dispose() {
    AwesomeNotifications().cancelAll();
    super.dispose();
  }

  Future<void> _fetchShiftData() async {
    if (!_authController.isAuthenticated) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Authentication required';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _showEmptyState = false;
    });

    try {
      final startOfWeek = _currentWeekStart.toIso8601String().split('T')[0];

      final response = await http.get(
        Uri.parse('$_baseUrl/shift-dashboard/weekly'),
        headers: {
          'Authorization': 'Bearer ${_authController.token}'
        },
      );

      debugPrint('RESPONSE STATUS: ${response.statusCode}');
      debugPrint('RESPONSE BODY: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');

      if (!mounted) return;

      Map<String, dynamic> data;
      try {
        data = json.decode(response.body) as Map<String, dynamic>;
        debugPrint('PARSED DATA: $data');
      } catch (e) {
        debugPrint('JSON PARSE ERROR: $e');
        setState(() {
          _isLoading = false;
          _errorMessage = "Could not parse API response: $e";
          _showEmptyState = false;
        });
        return;
      }

      if (response.statusCode == 200 && data['success'] == true) {
        if (!data.containsKey('data') ||
            !(data['data'] as Map<String, dynamic>).containsKey('grouped_shifts')) {
          setState(() {
            _isLoading = false;
            _errorMessage = "API response missing 'grouped_shifts'";
            _showEmptyState = false;
          });
          debugPrint('API response missing grouped_shifts');
          return;
        }

        dynamic groupedRaw = data['data']['grouped_shifts'];
        Map<String, dynamic> groupedShifts = {};
        if (groupedRaw is Map<String, dynamic>) {
          groupedShifts = groupedRaw;
        } else if (groupedRaw is List) {
          for (var i = 0; i < groupedRaw.length; i++) {
            final dayEntry = groupedRaw[i];
            if (dayEntry is Map && dayEntry.containsKey('day_name')) {
              groupedShifts[dayEntry['day_name']] = dayEntry;
            } else {
              groupedShifts[i.toString()] = dayEntry;
            }
          }
        } else {
          debugPrint('Unknown grouped_shifts type: ${groupedRaw.runtimeType}');
        }

        final weekDaysData = data['data']['week_days'] as List<dynamic>? ?? [];
        final currentWeekRange = data['data']['current_week_range'] as String? ?? '';

        final hasShifts = groupedShifts.values.any((v) =>
            (v is Map<String, dynamic>) &&
                v['shifts'] is List &&
                (v['shifts'] as List).isNotEmpty
        );

        await _scheduleShiftNotifications(groupedShifts);

        setState(() {
          _groupedShifts = groupedShifts;
          _weekDays = weekDaysData.cast<Map<String, dynamic>>();
          _currentWeekRange = currentWeekRange;
          _isLoading = false;
          _showEmptyState = !hasShifts;
        });
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = data['message'] ?? 'Failed to load shifts';
          _showEmptyState = false;
        });
        debugPrint('API error: ${data['message']}');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = "Network or unknown error: $e";
        _showEmptyState = false;
      });
      debugPrint('Exception in fetchShiftData: $e');
    }
  }

  void _navigateToWeek(bool next) {
    setState(() {
      _currentWeekStart = next
          ? _currentWeekStart.add(Duration(days: 7))
          : _currentWeekStart.subtract(Duration(days: 7));
      _fetchShiftData();
    });
  }

  Color _getShiftColor(String? shiftType) {
    if (shiftType == null) return Colors.blue.shade50;
    switch (shiftType.toLowerCase()) {
      case 'sick_leave':
        return Colors.red.shade50;
      case 'vacation':
        return Colors.green.shade50;
      default:
        return Colors.blue.shade50;
    }
  }

  Color _getShiftTextColor(String? shiftType) {
    if (shiftType == null) return Colors.blue.shade800;
    switch (shiftType.toLowerCase()) {
      case 'sick_leave':
        return Colors.red.shade800;
      case 'vacation':
        return Colors.green.shade800;
      default:
        return Colors.blue.shade800;
    }
  }

  IconData _getShiftIcon(String? shiftType) {
    if (shiftType == null) return Icons.access_time;
    switch (shiftType.toLowerCase()) {
      case 'sick_leave':
        return Icons.medical_services;
      case 'vacation':
        return Icons.calendar_today;
      default:
        return Icons.access_time;
    }
  }

  /// --- TIMEZONE UTILITY FUNCTIONS ---

  /// Robustly parse and format as Brisbane time, for all use-cases
  String _formatBrisbaneTime(String date, String? time, {bool showDate = false}) {
    if (time == null || time.isEmpty) return '';
    // Handles full ISO strings e.g. 2025-07-02T22:00:00.000Z
    if (time.contains('T')) {
      try {
        DateTime utc = DateTime.parse(time).toUtc();
        final local = tz.TZDateTime.from(utc, brisbane);
        return DateFormat(showDate ? 'dd/MM/yyyy HH:mm' : 'HH:mm').format(local);
      } catch (e) {
        return time;
      }
    }
    // Otherwise, treat as time for the provided date in Brisbane time
    try {
      final dateTime = tz.TZDateTime(
        brisbane,
        int.parse(date.substring(0, 4)),
        int.parse(date.substring(5, 7)),
        int.parse(date.substring(8, 10)),
        int.parse(time.substring(0, 2)),
        int.parse(time.substring(3, 5)),
      );
      return DateFormat(showDate ? 'dd/MM/yyyy HH:mm' : 'HH:mm').format(dateTime);
    } catch (e) {
      return time;
    }
  }

  /// Parse to a TZDateTime for scheduling notifications etc.
  tz.TZDateTime _parseToBrisbaneTZ(String date, String time) {
    if (time.contains('T')) {
      DateTime utc = DateTime.parse(time).toUtc();
      return tz.TZDateTime.from(utc, brisbane);
    }
    return tz.TZDateTime(
      brisbane,
      int.parse(date.substring(0, 4)),
      int.parse(date.substring(5, 7)),
      int.parse(date.substring(8, 10)),
      int.parse(time.substring(0, 2)),
      int.parse(time.substring(3, 5)),
    );
  }

  /// -------------------------

Widget _buildDayCard(String dayName, Map<String, dynamic> dayData) {
  final shifts = dayData['shifts'] as List<dynamic>;
  final date = dayData['formatted_date'] as String;
  final rawDate = dayData['date'] as String? ?? '';
  final isToday = _weekDays.firstWhere(
    (day) => day['day_name'] == dayName,
    orElse: () => {'is_today': false},
  )['is_today'] as bool;

  return Card(
    elevation: 2,
    margin: EdgeInsets.symmetric(vertical: 8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    ),
    color: isToday ? Colors.blue.shade50 : Colors.white,
    child: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                dayName,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isToday ? Colors.blue.shade800 : Colors.grey.shade800,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isToday ? Colors.blue.shade100 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  date,
                  style: TextStyle(
                    color: isToday ? Colors.blue.shade800 : Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          if (shifts.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.hourglass_empty, size: 40, color: Colors.grey.shade400),
                    SizedBox(height: 8),
                    Text(
                      'No shifts scheduled',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ...shifts.map((shift) {
              final isDayOff = shift['is_day_off'] ?? false;
              final startTime = shift['start_time'] ?? '';
              final endTime = shift['end_time'] ?? '';
              // No shiftType/leaveType/jobType
              final dateForParsing = shift['date'] ?? rawDate;

              return Container(
                margin: EdgeInsets.only(bottom: 12),
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50, // You can customize per shift if needed
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isDayOff ? Icons.beach_access : Icons.access_time,
                        color: isDayOff ? Colors.orange.shade700 : Colors.blue.shade700,
                        size: 20,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // No job/leave/shiftType label
                          if (isDayOff)
                            Text(
                              'Day Off',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          else ...[
                            Text(
                              '${_formatBrisbaneTime(dateForParsing, startTime)} - ${_formatBrisbaneTime(dateForParsing, endTime)}',
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList()
        ],
      ),
    ),
  );
}


  Widget _buildWeekNavigation() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(16)),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 3,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left),
            onPressed: () => _navigateToWeek(false),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey.shade100,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Text(
            _currentWeekRange,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey.shade800,
            ),
          ),
          IconButton(
            icon: Icon(Icons.chevron_right),
            onPressed: () => _navigateToWeek(true),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey.shade100,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayPills() {
    return Container(
      height: 80,
      padding: EdgeInsets.symmetric(horizontal: 8),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _weekDays.length,
        itemBuilder: (context, index) {
          final day = _weekDays[index];
          final isToday = day['is_today'] as bool;
          final dayName = day['short_day'] as String;
          final dayNumber = day['day_number'].toString();

          return Container(
            width: 60,
            margin: EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  dayName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isToday ? Colors.blue.shade800 : Colors.grey.shade600,
                  ),
                ),
                SizedBox(height: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: isToday ? Colors.blue.shade800 : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isToday ? Colors.blue.shade800 : Colors.grey.shade300,
                      width: 1,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      dayNumber,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isToday ? Colors.white : Colors.grey.shade800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Column(
        children: [
          Container(
            height: 60,
            color: Colors.white,
          ),
          SizedBox(height: 16),
          Container(
            height: 80,
            color: Colors.white,
          ),
          SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: 5,
              itemBuilder: (context, index) {
                return Container(
                  margin: EdgeInsets.all(8),
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.grey[50],
      appBar: AppBar(
        title: Text('Shift Dashboard', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        backgroundColor: themedata.isdark ? Colors.grey[900] : Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            color: themedata.isdark ? Colors.white : Colors.black,
            onPressed: _fetchShiftData,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: _buildMainContent(),
    );
  }

  Widget _buildMainContent() {
    if (_isLoading) {
      return _buildLoadingShimmer();
    }
    if (_errorMessage != null) {
      return _buildErrorWidget();
    }
    if (_showEmptyState) {
      return _buildEmptyStateWidget();
    }
    return Column(
      children: [
        _buildWeekNavigation(),
        _buildDayPills(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _fetchShiftData,
            color: Colors.blue,
            child: ListView(
              padding: EdgeInsets.all(16),
              children: _groupedShifts!.entries
                  .map((entry) => _buildDayCard(entry.key, entry.value))
                  .toList(),
            ),
          ),
        ),
      ],
    );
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
                color: Colors.red.shade50,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.error_outline, size: 48, color: Colors.red.shade400),
            ),
            SizedBox(height: 24),
            Text(
              'Error Loading Shifts',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade600,
              ),
            ),
            SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey.shade600,
              ),
            ),
            SizedBox(height: 24),
            ElevatedButton.icon(
              icon: Icon(Icons.refresh),
              label: Text('Try Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                foregroundColor: Colors.red.shade600,
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _fetchShiftData,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyStateWidget() {
    return Column(
      children: [
        _buildWeekNavigation(),
        _buildDayPills(),
        Expanded(
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.calendar_today, size: 48, color: Colors.blue.shade400),
                  ),
                  SizedBox(height: 24),
                  Text(
                    'No Shifts Scheduled',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade600,
                    ),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Check back later or contact your manager\nfor schedule updates',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: _fetchShiftData,
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blue.shade400),
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Refresh', style: TextStyle(color: Colors.blue.shade600)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
