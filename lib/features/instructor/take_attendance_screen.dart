import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../models/attendance_model.dart';
import '../../services/database_service.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:qr_flutter/qr_flutter.dart';
import 'dart:convert';

enum AttendanceStep { setup, taking }
enum AttendanceMethod { manual, scan, showQr }

class TakeAttendanceScreen extends StatefulWidget {
  final ClassModel classModel;

  const TakeAttendanceScreen({super.key, required this.classModel});

  @override
  State<TakeAttendanceScreen> createState() => _TakeAttendanceScreenState();
}

class _TakeAttendanceScreenState extends State<TakeAttendanceScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final MobileScannerController controller = MobileScannerController();
  bool isScanning = false;
  List<String> presentStudents = [];
  bool _isSaving = false;



  AttendanceMethod _method = AttendanceMethod.manual;
  Map<String, String> _studentNames = {};
  List<String> _allStudentIds = [];
  bool _isLoadingStudents = true;
  bool _isScannerInitializing = false;
  
  // New state variables for enhancements
  AttendanceStep _currentStep = AttendanceStep.setup;
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _sessionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    try {
      _allStudentIds = List<String>.from(widget.classModel.studentIds);
      if (_allStudentIds.isNotEmpty) {
        final users = await _databaseService.getUsersByIds(_allStudentIds);
        for (var user in users) {
          _studentNames[user['uid']] = user['name'] ?? 'Unknown';
        }
      }
    } catch (e) {
      debugPrint('Error loading students: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingStudents = false;
        });
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    _sessionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Take Attendance - ${widget.classModel.name}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_currentStep == AttendanceStep.taking) {
               setState(() {
                 _currentStep = AttendanceStep.setup;
                 isScanning = false;
                 controller.stop();
               });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: _currentStep == AttendanceStep.taking ? [
          IconButton(
            icon: Icon(_method == AttendanceMethod.manual 
                ? Icons.qr_code 
                : _method == AttendanceMethod.showQr 
                    ? Icons.qr_code_scanner 
                    : Icons.list),
            tooltip: 'Switch Mode',
            onPressed: () {
              setState(() {
                if (_method == AttendanceMethod.manual) {
                  _method = AttendanceMethod.showQr;
                  controller.stop();
                } else if (_method == AttendanceMethod.showQr) {
                  _method = AttendanceMethod.scan;
                } else {
                  _method = AttendanceMethod.manual;
                  controller.stop();
                }
              });
            },
          ),
        ] : null,
      ),
      body: _currentStep == AttendanceStep.setup
          ? _buildSetupView()
          : _buildTakingAttendanceView(),
    );
  }

  Widget _buildSetupView() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Attendance Details',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          // Date Picker
          InkWell(
            onTap: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate, // Defaults to today
                firstDate: DateTime(2000),
                lastDate: DateTime(2101),
              );
              if (picked != null && picked != _selectedDate) {
                setState(() {
                  _selectedDate = picked;
                });
              }
            },
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Date',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(
                DateFormat('yyyy-MM-dd').format(_selectedDate),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Session Number
          TextField(
            controller: _sessionController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Attendance Count (e.g., 1, 2)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.numbers),
            ),
          ),
          const SizedBox(height: 30),
          ElevatedButton(
            onPressed: () {
              if (_sessionController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter an attendance count')),
                );
                return;
              }
              setState(() {
                _currentStep = AttendanceStep.taking;
              });
            },
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
            ),
            child: const Text('Start Attendance', style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }

  Widget _buildTakingAttendanceView() {
    return Column(
      children: [
        // Mode Indicator
        Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          color: Colors.grey[200],
          width: double.infinity,
          child: Text(
            'Count: ${_sessionController.text} | Date: ${DateFormat('yyyy-MM-dd').format(_selectedDate)}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        
        Expanded(
          child: _method == AttendanceMethod.manual
              ? _buildManualAttendanceList()
              : _method == AttendanceMethod.scan 
                  ? _buildScannerView()
                  : _buildShowQrView(),
        ),
        
        // Save Button Section (Shared)
        Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.grey.withOpacity(0.2),
                spreadRadius: 1,
                blurRadius: 5,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Marked Present: ${presentStudents.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                ElevatedButton(
                  onPressed: presentStudents.isEmpty || _isSaving
                      ? null
                      : _saveAttendance,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 30, vertical: 12),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Save Attendance'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildManualAttendanceList() {
    if (_isLoadingStudents) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_allStudentIds.isEmpty) {
      return const Center(child: Text('No students enrolled in this class.'));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () {
                  setState(() {
                    presentStudents = List.from(_allStudentIds);
                  });
                },
                child: const Text('Select All'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  setState(() {
                    presentStudents.clear();
                  });
                },
                child: const Text('Deselect All'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: _allStudentIds.length,
            itemBuilder: (context, index) {
              final studentId = _allStudentIds[index];
              final studentName = _studentNames[studentId] ?? 'Unknown ($studentId)';
              final isSelected = presentStudents.contains(studentId);

              return Card(
                margin: const EdgeInsets.only(bottom: 8.0),
                color: isSelected ? Colors.green[50] : null,
                child: CheckboxListTile(
                  value: isSelected,
                  title: Text(studentName),
                  subtitle: Text(studentId),
                  secondary: CircleAvatar(
                    backgroundColor: isSelected ? Colors.green : Colors.grey,
                    child: const Icon(Icons.person, color: Colors.white),
                  ),
                  onChanged: (bool? value) {
                    setState(() {
                      if (value == true) {
                        presentStudents.add(studentId);
                      } else {
                        presentStudents.remove(studentId);
                      }
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildScannerView() {
    return Column(
      children: [
        // QR Scanner Section
        Expanded(
          flex: 2,
          child: _method == AttendanceMethod.scan
              ? _buildQrScanner()
              : Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner,
                        size: 100,
                        color: Colors.blue,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'QR Code Scanner',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 40.0),
                        child: Text(
                          'Scan student QR codes to mark attendance',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                      const SizedBox(height: 30),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (_isScannerInitializing || isScanning) return;
                          
                          setState(() {
                            _isScannerInitializing = true;
                          });

                          try {
                            // Ensure any previous session is stopped
                            await controller.stop();
                            
                            await controller.start();
                            if (mounted) {
                              setState(() {
                                // isScanning = true; // No longer needed with enum
                                _isScannerInitializing = false;
                              });
                            }
                          } catch (e) {
                            debugPrint('Error starting scanner: $e');
                            if (mounted) {
                              setState(() {
                                _isScannerInitializing = false;
                              });
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Error starting scanner: $e')),
                              );
                            }
                          }
                        },
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Start Scanning'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 30, vertical: 15),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        // Present Students List (Scanner View only shows recent scans or list)
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Scanned Students',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_method == AttendanceMethod.scan)
                        IconButton(
                          icon: const Icon(Icons.stop),
                          onPressed: () {
                            setState(() {
                              // isScanning = false; // logic handled by enum toggle in app bar
                            });
                            controller.stop();
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: presentStudents.isEmpty
                        ? const Center(
                            child: Text(
                              'No students scanned yet',
                              style: TextStyle(color: Colors.grey),
                            ),
                          )
                        : ListView.builder(
                            itemCount: presentStudents.length,
                            itemBuilder: (context, index) {
                              final id = presentStudents[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8.0),
                                child: ListTile(
                                  leading: const Icon(Icons.check_circle, color: Colors.green),
                                  title: Text(_studentNames[id] ?? id),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.close, color: Colors.red),
                                    onPressed: () {
                                      setState(() {
                                        presentStudents.removeAt(index);
                                      });
                                    },
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQrScanner() {
    return Stack(
      children: [
        MobileScanner(
          controller: controller,
          onDetect: (capture) {
            final List<Barcode> barcodes = capture.barcodes;
            for (final barcode in barcodes) {
              if (barcode.rawValue != null &&
                  !presentStudents.contains(barcode.rawValue)) {
                
                // Optional: Verify if scanned ID is actually enrolled
                if (!_allStudentIds.isEmpty && !_allStudentIds.contains(barcode.rawValue)) {
                   ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Student ${barcode.rawValue} not enrolled!'),
                      backgroundColor: Colors.orange,
                      duration: const Duration(milliseconds: 1000),
                    ),
                  );
                  continue; 
                }

                setState(() {
                  presentStudents.add(barcode.rawValue!);
                });

                // Show success feedback
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Scanned: ${_studentNames[barcode.rawValue] ?? barcode.rawValue}'),
                    duration: const Duration(milliseconds: 500),
                  ),
                );
              }
            }
          },
        ),
        Positioned(
          top: 20,
          right: 20,
          child: FloatingActionButton.small(
            onPressed: () {
              controller.toggleTorch();
            },
            child: const Icon(Icons.flash_on),
          ),
        ),
        // Overlay guide
        Container(
          decoration: ShapeDecoration(
            shape: QrScannerOverlayShape(
              borderColor: Colors.blue,
              borderRadius: 10,
              borderLength: 30,
              borderWidth: 10,
              cutOutSize: 250,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _saveAttendance() async {
    setState(() {
      _isSaving = true;
    });

    try {
      List<AttendanceModel> attendanceList = [];
      DateTime now = DateTime.now();
      
      // Use the selected date but keep current time
      DateTime attendanceDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        now.hour,
        now.minute,
        now.second
      );

      final int sessionNum = int.tryParse(_sessionController.text) ?? 1;

      for (String studentId in _allStudentIds) {
        String status = presentStudents.contains(studentId) ? 'present' : 'absent';
        
        AttendanceModel attendance = AttendanceModel(
          id: '${widget.classModel.id}_${attendanceDate.millisecondsSinceEpoch}_$studentId',
          classId: widget.classModel.id,
          studentId: studentId,
          date: attendanceDate,
          status: status,
          checkInTime: now,
          sessionNumber: sessionNum,
        );
        attendanceList.add(attendance);
      }

      await _databaseService.markMultipleAttendance(attendanceList);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance saved successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving attendance: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _buildShowQrView() {
    // Generate Token
    final String sessionQrData = jsonEncode({
      'cis': widget.classModel.id,
      'ts': _selectedDate.millisecondsSinceEpoch,
      'sn': int.tryParse(_sessionController.text) ?? 1,
    });

    return StreamBuilder<List<AttendanceModel>>(
      stream: _databaseService.getLiveAttendance(widget.classModel.id, _selectedDate),
      builder: (context, snapshot) {
        int liveCount = 0;
        if (snapshot.hasData) {
          liveCount = snapshot.data!
              .where((a) => a.status == 'present')
              .length;
        }

        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 20),
                const Text(
                  'Student Scan Mode',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Ask students to scan this QR code',
                  style: TextStyle(color: Colors.grey, fontSize: 16),
                ),
                const SizedBox(height: 30),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: QrImageView(
                    data: sessionQrData,
                    version: QrVersions.auto,
                    size: 250.0,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 40),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Live Count',
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$liveCount',
                        style: const TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      const Text(
                        'Students Present',
                        style: TextStyle(color: Colors.blue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Custom painter for overlay to mimic qr_code_scanner visual
class QrScannerOverlayShape extends ShapeBorder {
  final Color borderColor;
  final double borderWidth;
  final Color overlayColor;
  final double borderRadius;
  final double borderLength;
  final double cutOutSize;
  final double cutOutBottomOffset;

  const QrScannerOverlayShape({
    this.borderColor = Colors.red,
    this.borderWidth = 10.0,
    this.overlayColor = const Color.fromRGBO(0, 0, 0, 80),
    this.borderRadius = 0,
    this.borderLength = 40,
    this.cutOutSize = 250,
    this.cutOutBottomOffset = 0,
  });

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(getOuterPath(rect), Offset.zero);
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    Path _getRectPath(Rect rect, double width) {
      return Path()
        ..moveTo(rect.left, rect.bottom)
        ..lineTo(rect.left, rect.top)
        ..lineTo(rect.right, rect.top)
        ..lineTo(rect.right, rect.bottom)
        ..lineTo(rect.left, rect.bottom);
    }

    return _getRectPath(rect, borderWidth);
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final width = rect.width;
    final borderWidthSize = width / 2;
    final height = rect.height;
    final borderOffset = borderWidth / 2;
    final _cutOutSize = cutOutSize;
    final _cutOutBottomOffset = cutOutBottomOffset;

    final backgroundPaint = Paint()
      ..color = overlayColor
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth;

    final boxPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.fill;

    final cutOutRect = Rect.fromLTWH(
      rect.left + width / 2 - _cutOutSize / 2 + borderOffset,
      rect.top + height / 2 - _cutOutSize / 2 + borderOffset - _cutOutBottomOffset,
      _cutOutSize - borderWidth,
      _cutOutSize - borderWidth,
    );

    canvas
      ..saveLayer(
        rect,
        backgroundPaint,
      )
      ..drawRect(
        rect,
        backgroundPaint,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          cutOutRect,
          Radius.circular(borderRadius),
        ),
        Paint()..blendMode = BlendMode.clear,
      )
      ..restore();

    final borderRect = RRect.fromRectAndRadius(
      cutOutRect,
      Radius.circular(borderRadius),
    );
    
    // Draw corners
    _drawCorner(canvas, borderRect.outerRect, borderPaint, borderLength);
  }

  void _drawCorner(Canvas canvas, Rect rect, Paint paint, double length) {
      // Top left
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(length, 0), paint);
      canvas.drawLine(rect.topLeft, rect.topLeft + Offset(0, length), paint);

      // Top right
      canvas.drawLine(rect.topRight, rect.topRight - Offset(length, 0), paint);
      canvas.drawLine(rect.topRight, rect.topRight + Offset(0, length), paint);

      // Bottom right
      canvas.drawLine(rect.bottomRight, rect.bottomRight - Offset(length, 0), paint);
      canvas.drawLine(rect.bottomRight, rect.bottomRight - Offset(0, length), paint);

      // Bottom left
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft + Offset(length, 0), paint);
      canvas.drawLine(rect.bottomLeft, rect.bottomLeft - Offset(0, length), paint);
  }

  @override
  ShapeBorder scale(double t) {
    return QrScannerOverlayShape(
      borderColor: borderColor,
      borderWidth: borderWidth,
      overlayColor: overlayColor,
    );
  }
}