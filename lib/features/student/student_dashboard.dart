import 'package:class_management_system/core/utils/extensions.dart';
import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/attendance_model.dart';
import '../../providers/auth_provider.dart';
import 'package:provider/provider.dart';
import '../../services/database_service.dart';
import '../../core/constants/app_constants.dart';
import '../shared/profiles_screen.dart';
import '../shared/scan_status_dialog.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'dart:convert';

class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  final DatabaseService _databaseService = DatabaseService();
  List<ClassModel> _classes = [];
  Map<String, List<AttendanceModel>> _attendanceMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
  }

  Stream<Map<String, List<AttendanceModel>>> _getClassAttendanceStream(List<String> classIds) {
    if (classIds.isEmpty) return Stream.value({});
    
    // We'll combine streams for each class
    // For simplicity, we'll return a stream that emits the overall map
    // Note: This is an expensive operation if many classes are joined.
    // In a production app, we would prefer a more optimized structure.
    return Stream.fromFuture(Future.wait(classIds.map((id) => _databaseService.getStudentAttendance(
      Provider.of<AuthProvider>(context, listen: false).user!.uid, id))))
    .asyncMap((lists) {
      Map<String, List<AttendanceModel>> map = {};
      for (int i = 0; i < classIds.length; i++) {
        map[classIds[i]] = lists[i];
      }
      return map;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Student Dashboard'),
          flexibleSpace: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: AppConstants.primaryGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          bottom: TabBar(
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(icon: Icon(Icons.class_rounded), text: 'Classes'),
              Tab(icon: Icon(Icons.analytics_rounded), text: 'Attendance'),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => setState(() {}),
              tooltip: 'Refresh',
            ),
            IconButton(
              icon: const Icon(Icons.person_rounded),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfileScreen(),
                  ),
                );
              },
              tooltip: 'Profile',
            ),
            const SizedBox(width: AppConstants.spacingSm),
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ElevatedButton.icon(
                onPressed: () => _showScanDialog(context),
                icon: const Icon(Icons.qr_code_scanner, size: 18),
                label: const Text('Scan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppConstants.primaryTeal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showJoinClassDialog,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Join Class'),
          elevation: AppConstants.elevationMd,
        ),
        body: Consumer<AuthProvider>(
          builder: (context, authProvider, _) {
            if (authProvider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            final user = authProvider.user;
            if (user == null) {
              return const Center(child: Text('User not found. Please log in again.'));
            }

            return StreamBuilder<List<ClassModel>>(
              stream: _databaseService.getStudentClassesStream(user.enrolledClasses),
              builder: (context, classesSnapshot) {
                if (classesSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final classes = classesSnapshot.data ?? [];
                
                return FutureBuilder<Map<String, List<AttendanceModel>>>(
                  future: _loadAllAttendance(user.uid, classes.map((c) => c.id).toList()),
                  builder: (context, attendanceSnapshot) {
                    final attendanceMap = attendanceSnapshot.data ?? {};

                    return TabBarView(
                      children: [
                        // Classes Tab
                        _buildClassesTab(classes),
                        // Attendance Tab
                        _buildAttendanceTab(classes, attendanceMap),
                      ],
                    );
                  }
                );
              },
            );
          },
        ),
      ),
    );
  }

  Future<Map<String, List<AttendanceModel>>> _loadAllAttendance(String userId, List<String> classIds) async {
    Map<String, List<AttendanceModel>> map = {};
    for (var id in classIds) {
      map[id] = await _databaseService.getStudentAttendance(userId, id);
    }
    return map;
  }

  Widget _buildClassesTab(List<ClassModel> classes) {
    if (classes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spacingXl),
              decoration: BoxDecoration(
                color: AppConstants.primaryTeal.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.class_rounded,
                size: 80,
                color: AppConstants.primaryTeal,
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              'No classes enrolled',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: AppConstants.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              'Join a class to get started',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppConstants.textSecondary,
              ),
            ),
            const SizedBox(height: AppConstants.spacingXl),
            ElevatedButton.icon(
              onPressed: _showJoinClassDialog,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Join Class'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.spacingXl,
                  vertical: AppConstants.spacingMd,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Since we are using StreamBuilder, the stream itself might not need refresh,
        // but it satisfies the UI expectation.
        setState(() {});
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        itemCount: classes.length,
        itemBuilder: (context, index) {
          ClassModel classModel = classes[index];
          return Card(
            elevation: AppConstants.elevationSm,
            margin: const EdgeInsets.only(bottom: AppConstants.spacingMd),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
            ),
            child: InkWell(
              onTap: () => _showClassAttendance(classModel, {}),
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingMd),
                child: Row(
                  children: [
                    // Icon Container
                    Container(
                      padding: const EdgeInsets.all(AppConstants.spacingMd),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppConstants.primaryTeal,
                            AppConstants.primaryLight,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                      ),
                      child: const Icon(
                        Icons.class_rounded,
                        size: 32,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: AppConstants.spacingMd),
                    
                    // Class Info
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            classModel.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppConstants.textPrimary,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          Text(
                            'Code: ${classModel.code}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppConstants.textSecondary,
                            ),
                          ),
                          const SizedBox(height: AppConstants.spacingXs),
                          Row(
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: AppConstants.textSecondary,
                              ),
                              const SizedBox(width: AppConstants.spacingXs),
                              Expanded(
                                child: Text(
                                  classModel.schedule.toFormattedString(),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppConstants.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (classModel.room != null) ...[
                            const SizedBox(height: AppConstants.spacingXs),
                            Row(
                              children: [
                                Icon(
                                  Icons.room_rounded,
                                  size: 14,
                                  color: AppConstants.textSecondary,
                                ),
                                const SizedBox(width: AppConstants.spacingXs),
                                Text(
                                  'Room: ${classModel.room}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppConstants.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    
                    // Arrow Icon
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 16,
                      color: AppConstants.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showJoinClassDialog() {
    final TextEditingController codeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join Class'),
        content: TextField(
          controller: codeController,
          decoration: const InputDecoration(
            labelText: 'Class Code',
            hintText: 'Enter class code provided by instructor',
            prefixIcon: Icon(Icons.code_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (codeController.text.isNotEmpty) {
                Navigator.pop(context);
                _joinClass(codeController.text.trim());
              }
            },
            child: const Text('Join'),
          ),
        ],
      ),
    );
  }

  Future<void> _joinClass(String code) async {
    // No need to set _isLoading here, AuthProvider will trigger rebuild
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      await _databaseService.joinClass(code, authProvider.user!.uid);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Joined class successfully!'),
            backgroundColor: AppConstants.successGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error joining class: $e'),
            backgroundColor: AppConstants.errorRed,
          ),
        );
      }
    }
  }

  Widget _buildAttendanceTab(List<ClassModel> classes, Map<String, List<AttendanceModel>> attendanceMap) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spacingMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Overall Statistics Card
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
                children: [
                  Text(
                    'Overall Attendance',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: AppConstants.spacingLg),
                  _buildOverallStats(attendanceMap),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConstants.spacingLg),
          
          // Class-wise Attendance Header
          Text(
            'Class-wise Attendance',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: AppConstants.textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.spacingMd),
          
          // Class-wise Cards
          ...classes.map((classModel) {
            return Card(
              margin: const EdgeInsets.only(bottom: AppConstants.spacingMd),
              elevation: AppConstants.elevationSm,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: InkWell(
                onTap: () => _showClassAttendance(classModel, attendanceMap),
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppConstants.spacingSm),
                            decoration: BoxDecoration(
                              color: AppConstants.primaryTeal.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                            ),
                            child: const Icon(
                              Icons.class_rounded,
                              size: 20,
                              color: AppConstants.primaryTeal,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingSm),
                          Expanded(
                            child: Text(
                              classModel.name,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      _buildClassStats(classModel.id, attendanceMap),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  Widget _buildOverallStats(Map<String, List<AttendanceModel>> attendanceMap) {
    int totalPresent = 0;
    int totalAbsent = 0;
    int totalRecords = 0;

    for (var attendanceList in attendanceMap.values) {
      for (var attendance in attendanceList) {
        int weight = attendance.sessionNumber ?? 1;
        if (attendance.status == 'present') {
          totalPresent += weight;
        } else if (attendance.status == 'absent') {
          totalAbsent += weight;
        }
        totalRecords += weight;
      }
    }

    double overallRate =
    totalRecords > 0 ? (totalPresent / totalRecords) * 100 : 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statCard('Present', totalPresent, Colors.white, Icons.check_circle_rounded),
            _statCard('Absent', totalAbsent, Colors.white70, Icons.cancel_rounded),
          ],
        ),
        const SizedBox(height: AppConstants.spacingLg),
        Container(
          padding: const EdgeInsets.all(AppConstants.spacingMd),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                child: LinearProgressIndicator(
                  value: overallRate / 100,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  color: Colors.white,
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Text(
                'Overall Attendance: ${overallRate.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statCard(String title, int count, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 36, color: color),
        const SizedBox(height: AppConstants.spacingSm),
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            color: color.withOpacity(0.9),
          ),
        ),
      ],
    );
  }

  Widget _buildClassStats(String classId, Map<String, List<AttendanceModel>> attendanceMap) {
    List<AttendanceModel>? attendanceList = attendanceMap[classId];

    if (attendanceList == null || attendanceList.isEmpty) {
      return Text(
        'No attendance records',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppConstants.textSecondary,
        ),
      );
    }

    int present = 0;
    int absent = 0;
    int total = 0;

    for (var attendance in attendanceList) {
      int weight = attendance.sessionNumber ?? 1;
      if (attendance.status == 'present') {
        present += weight;
      } else if (attendance.status == 'absent') {
        absent += weight;
      }
      total += weight;
    }

    double rate = total > 0 ? (present / total) * 100 : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppConstants.successGreen,
                ),
                const SizedBox(width: AppConstants.spacingXs),
                Text(
                  'Present: $present',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            Row(
              children: [
                Icon(
                  Icons.cancel_rounded,
                  size: 16,
                  color: AppConstants.errorRed,
                ),
                const SizedBox(width: AppConstants.spacingXs),
                Text(
                  'Absent: $absent',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppConstants.spacingSm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
          child: LinearProgressIndicator(
            value: rate / 100,
            backgroundColor: AppConstants.borderGray,
            color: rate >= 75 
                ? AppConstants.successGreen 
                : rate >= 50 
                    ? AppConstants.warningAmber 
                    : AppConstants.errorRed,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: AppConstants.spacingXs),
        Text(
          'Attendance Rate: ${rate.toStringAsFixed(1)}%',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: rate >= 75 
                ? AppConstants.successGreen 
                : rate >= 50 
                    ? AppConstants.warningAmber 
                    : AppConstants.errorRed,
          ),
        ),
      ],
    );
  }

  void _showClassAttendance(ClassModel classModel, Map<String, List<AttendanceModel>> attendanceMap) {
    List<AttendanceModel>? attendanceList = attendanceMap[classModel.id];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Attendance - ${classModel.name}'),
        content: SizedBox(
          width: double.maxFinite,
          child: attendanceList == null || attendanceList.isEmpty
              ? const Center(
            child: Padding(
              padding: EdgeInsets.all(AppConstants.spacingXl),
              child: Text('No attendance records'),
            ),
          )
              : ListView.builder(
            shrinkWrap: true,
            itemCount: attendanceList.length,
            itemBuilder: (context, index) {
              AttendanceModel attendance = attendanceList[index];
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
                  title: Text(attendance.date.toDateOnly()),
                  subtitle: Text(
                    'Status: ${attendance.status.capitalize()} | Count: ${attendance.sessionNumber ?? 1}',
                  ),
                  trailing: attendance.checkInTime != null
                      ? Text(
                    attendance.checkInTime!.toTimeOnly(),
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                      : null,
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
  void _showScanDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => const _ScanAttendanceDialog(),
    );
  }
}

class _ScanAttendanceDialog extends StatefulWidget {
  const _ScanAttendanceDialog();

  @override
  State<_ScanAttendanceDialog> createState() => _ScanAttendanceDialogState();
}

class _ScanAttendanceDialogState extends State<_ScanAttendanceDialog> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        height: 450,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Scan Instructor QR',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: _isProcessing
                    ? const Center(child: CircularProgressIndicator())
                    : MobileScanner(
                        onDetect: (capture) {
                          final List<Barcode> barcodes = capture.barcodes;
                          for (final barcode in barcodes) {
                            if (barcode.rawValue != null) {
                              _processQrCode(barcode.rawValue!);
                              break; // Process only first valid code
                            }
                          }
                        },
                      ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Align QR code within the frame',
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processQrCode(String rawData) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      final Map<String, dynamic> data = jsonDecode(rawData);
      final String classId = data['cis'];
      final int timestamp = data['ts'];
      final int sessionNum = data['sn'];

      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final String studentId = authProvider.user!.uid;

      // Basic Validation: Check if within reasonable time window (e.g. 1 hour)
      final DateTime qrTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final Duration diff = DateTime.now().difference(qrTime);
      
      if (diff.inHours.abs() > 4) { // Allow 4 hours tolerance
         throw Exception('QR Code Expired');
      }

      // Mark Attendance
      DateTime date = DateTime.now(); // Check-in time
      
      // Use the QR date for record
      DateTime recordDate = DateTime(
        qrTime.year, 
        qrTime.month, 
        qrTime.day,
        date.hour,
        date.minute,
        date.second
      );

      AttendanceModel attendance = AttendanceModel(
        id: '${classId}_${recordDate.millisecondsSinceEpoch}_$studentId',
        classId: classId,
        studentId: studentId,
        date: recordDate,
        status: 'present',
        checkInTime: date,
        sessionNumber: sessionNum,
      );

      await _databaseService.markAttendance(attendance);

      if (mounted) {
        Navigator.pop(context); // Close scanner
        showDialog(
          context: context,
          builder: (context) => ScanStatusDialog(
            isSuccess: true,
            title: 'Attendance Marked!',
            message: 'You have been marked present for this session.',
            onDismiss: () => Navigator.pop(context),
          ),
        );
      }

    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false; // Allow retry
        });
        
        // Show lightweight error toast/snackbar instead of full dialog for retry
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid QR Code: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }
}