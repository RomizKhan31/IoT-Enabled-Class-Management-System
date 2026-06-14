import 'package:class_management_system/core/utils/extensions.dart';
import 'package:flutter/material.dart';
import '../../models/attendance_model.dart';
import '../../models/class_model.dart';
import '../../services/database_service.dart';
import '../../core/constants/app_constants.dart';
import 'take_attendance_screen.dart';
import 'reports_screen.dart';

class ClassDetailScreen extends StatefulWidget {
  final ClassModel classModel;

  const ClassDetailScreen({super.key, required this.classModel});

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  final DatabaseService _databaseService = DatabaseService();
  List<AttendanceModel> _attendanceList = [];
  Map<String, String> _studentNames = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadAttendance(),
      _loadStudentNames(),
    ]);
  }

  Future<void> _loadStudentNames() async {
    if (widget.classModel.studentIds.isEmpty) return;
    try {
      final users = await _databaseService.getUsersByIds(widget.classModel.studentIds);
      if (!mounted) return;
      setState(() {
        for (var user in users) {
          _studentNames[user['uid']] = user['name'] ?? 'Unknown';
        }
      });
    } catch (e) {
      debugPrint('Error loading student names: $e');
    }
  }

  Future<void> _loadAttendance() async {
    List<AttendanceModel> attendance = await _databaseService
        .getClassAttendance(widget.classModel.id);
    if (!mounted) return;
    setState(() {
      _attendanceList = attendance;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.classModel.name),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: AppConstants.primaryGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadData,
            tooltip: 'Refresh',
          ),
          const SizedBox(width: AppConstants.spacingSm),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Class Info Card
            Card(
              elevation: AppConstants.elevationMd,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppConstants.primaryGradient,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spacingSm),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          ),
                          child: const Icon(
                            Icons.info_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingSm),
                        Text(
                          'Class Information',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _infoRow('Class Code', widget.classModel.code),
                    _infoRow(
                      'Schedule',
                      widget.classModel.schedule.toFormattedString(),
                    ),
                    if (widget.classModel.department != null)
                      _infoRow('Department', widget.classModel.department!),
                    if (widget.classModel.room != null)
                      _infoRow('Room', widget.classModel.room!),
                    _infoRow(
                      'Total Students',
                      widget.classModel.studentIds.length.toString(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            
            // Quick Actions Header
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            
            // Action Cards Grid
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: AppConstants.spacingMd,
              mainAxisSpacing: AppConstants.spacingMd,
              childAspectRatio: 1.1,
              children: [
                _actionCard(
                  'Take Attendance',
                  Icons.qr_code_scanner_rounded,
                  AppConstants.primaryBlue,
                  AppConstants.primaryGradient,
                      () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TakeAttendanceScreen(
                          classModel: widget.classModel,
                        ),
                      ),
                    ).then((_) => _loadAttendance());
                  },
                ),
                _actionCard(
                  'View Reports',
                  Icons.analytics_rounded,
                  AppConstants.successGreen,
                  [AppConstants.successGreen, AppConstants.primaryTeal],
                      () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ReportsScreen(
                          classModel: widget.classModel,
                        ),
                      ),
                    );
                  },
                ),
                _actionCard(
                  'Student List',
                  Icons.people_rounded,
                  AppConstants.accentOrange,
                  AppConstants.accentGradient,
                      () {
                    _showStudentList();
                  },
                ),
                _actionCard(
                  'Attendance History',
                  Icons.history_rounded,
                  AppConstants.primaryTeal,
                  [AppConstants.primaryTeal, AppConstants.primaryLight],
                      () {
                    _showAttendanceHistory();
                  },
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spacingXl),
            
            // Recent Attendance Header
            Text(
              'Recent Attendance',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppConstants.textPrimary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            
            // Recent Attendance List
            _attendanceList.isEmpty
                ? Card(
              elevation: 0,
              color: AppConstants.backgroundLight,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingXl),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.event_busy_rounded,
                        size: 48,
                        color: AppConstants.textSecondary.withOpacity(0.5),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Text(
                        'No attendance records yet',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppConstants.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
                : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _attendanceList.take(5).length,
              itemBuilder: (context, index) {
                AttendanceModel attendance = _attendanceList[index];
                String studentName = _studentNames[attendance.studentId] ?? attendance.studentId;
                
                return Card(
                  margin: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                  elevation: AppConstants.elevationSm,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  ),
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(AppConstants.spacingSm),
                      decoration: BoxDecoration(
                        color: attendance.status == 'present'
                            ? AppConstants.successGreen.withOpacity(0.1)
                            : attendance.status == 'late'
                            ? AppConstants.warningAmber.withOpacity(0.1)
                            : AppConstants.errorRed.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                      ),
                      child: Icon(
                        attendance.status == 'present'
                            ? Icons.check_circle_rounded
                            : attendance.status == 'late'
                            ? Icons.schedule_rounded
                            : Icons.cancel_rounded,
                        color: attendance.status == 'present'
                            ? AppConstants.successGreen
                            : attendance.status == 'late'
                            ? AppConstants.warningAmber
                            : AppConstants.errorRed,
                      ),
                    ),
                    title: Text(
                      studentName,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${attendance.date.toDateOnly()} - ${attendance.status.capitalize()}',
                    ),
                    trailing: attendance.checkInTime != null
                        ? Text(
                      attendance.checkInTime!.toTimeOnly(),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppConstants.textSecondary,
                      ),
                    )
                        : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingXs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionCard(
      String title,
      IconData icon,
      Color color,
      List<Color> gradientColors,
      VoidCallback onTap,
      ) {
    return Card(
      elevation: AppConstants.elevationSm,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.white),
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStudentList() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Student List'),
        content: SizedBox(
          width: double.maxFinite,
          child: widget.classModel.studentIds.isEmpty 
              ? const Center(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.spacingXl),
              child: Text('No students enrolled.'),
            ),
          )
              : ListView.builder(
            shrinkWrap: true,
            itemCount: widget.classModel.studentIds.length,
            itemBuilder: (context, index) {
              String id = widget.classModel.studentIds[index];
              return Card(
                margin: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(AppConstants.spacingSm),
                    decoration: BoxDecoration(
                      color: AppConstants.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppConstants.primaryBlue,
                    ),
                  ),
                  title: Text(_studentNames[id] ?? id),
                  subtitle: Text(id),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showAttendanceHistory() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Attendance History'),
        content: SizedBox(
          width: double.maxFinite,
          child: _attendanceList.isEmpty
              ? const Center(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.spacingXl),
              child: Text('No attendance records.'),
            ),
          )
              : ListView.builder(
            shrinkWrap: true,
            itemCount: _attendanceList.length,
            itemBuilder: (context, index) {
              AttendanceModel attendance = _attendanceList[index];
              String studentName = _studentNames[attendance.studentId] ?? attendance.studentId;
              
              return Card(
                margin: const EdgeInsets.only(bottom: AppConstants.spacingSm),
                child: ListTile(
                  leading: Icon(
                    attendance.status == 'present'
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: attendance.status == 'present'
                        ? AppConstants.successGreen
                        : AppConstants.errorRed,
                  ),
                  title: Text(studentName),
                  subtitle: Text(
                    '${attendance.date.toDateOnly()} - ${attendance.status}',
                  ),
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}