import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as excel;
import 'package:syncfusion_flutter_pdf/pdf.dart';
import '../../core/utils/extensions.dart';
import '../../services/database_service.dart';
import '../../models/class_model.dart';
import '../../services/file_handler/file_handler.dart';

class ReportsScreen extends StatefulWidget {
  final ClassModel classModel;

  const ReportsScreen({super.key, required this.classModel});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isGenerating = false;
  Map<String, dynamic>? _reportData;
  Map<String, String> _studentNames = {};

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadReportData();
    await _loadStudentNames();
  }

  Future<void> _loadReportData() async {
    final data = await _databaseService
        .generateAttendanceReport(widget.classModel.id);
    setState(() {
      _reportData = data;
    });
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Reports - ${widget.classModel.name}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Statistics Card
            Card(
              elevation: 3,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    const Text(
                      'Attendance Statistics',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _reportData == null
                        ? const CircularProgressIndicator()
                        : _buildStatistics(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Export Options
            const Text(
              'Export Reports',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.3,
              children: [
                _exportCard(
                  'PDF Report',
                  Icons.picture_as_pdf,
                  Colors.red,
                  _isGenerating ? null : () => _generatePDFReport(),
                ),
                _exportCard(
                  'Excel Report',
                  Icons.table_chart,
                  Colors.green,
                  _isGenerating ? null : () => _generateExcelReport(),
                ),
                _exportCard(
                  'Summary',
                  Icons.summarize,
                  Colors.blue,
                  _isGenerating ? null : _showSummary,
                ),
                _exportCard(
                  'Detailed',
                  Icons.list_alt,
                  Colors.orange,
                  _isGenerating ? null : _showDetailedReport,
                ),
              ],
            ),
            if (_isGenerating) ...[
              const SizedBox(height: 24),
              const Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Generating report...'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatistics() {
    if (_reportData == null) return Container();

    Map<String, Map<String, int>> studentStats =
    _reportData!['studentStats'] as Map<String, Map<String, int>>;
    int totalClasses = _reportData!['totalClasses'] as int;

    int totalPresent = 0;
    int totalAbsent = 0;

    studentStats.forEach((_, stats) {
      totalPresent += stats['present']!;
      totalAbsent += stats['absent']!;
    });

    int totalRecords = totalPresent + totalAbsent;
    double overallAttendanceRate =
        totalRecords > 0 ? (totalPresent / totalRecords) * 100 : 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem('Total Classes', totalClasses.toString(), Icons.class_),
            _statItem(
                'Total Students', studentStats.length.toString(), Icons.people),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _statItem('Present', totalPresent.toString(), Icons.check_circle,
                Colors.green),
            _statItem('Absent', totalAbsent.toString(), Icons.cancel,
                Colors.red),
          ],
        ),
        const SizedBox(height: 16),
        LinearProgressIndicator(
          value: overallAttendanceRate / 100,
          backgroundColor: Colors.grey[300],
          color: Colors.blue,
          minHeight: 10,
        ),
        const SizedBox(height: 8),
        Text(
          'Overall Attendance Rate: ${overallAttendanceRate.toStringAsFixed(1)}%',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _statItem(String label, String value, IconData icon,
      [Color? color]) {
    return Column(
      children: [
        Icon(icon, size: 30, color: color ?? Colors.blue),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _exportCard(
      String title, IconData icon, Color color, VoidCallback? onTap) {
    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generatePDFReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      // Create PDF document
      PdfDocument document = PdfDocument();
      PdfPage page = document.pages.add();
      PdfGraphics graphics = page.graphics;

      // Add title
      PdfFont titleFont = PdfStandardFont(PdfFontFamily.helvetica, 24);
      graphics.drawString(
        'Attendance Report',
        titleFont,
        brush: PdfSolidBrush(PdfColor(0, 0, 0)),
        bounds: const Rect.fromLTWH(0, 0, 500, 50),
      );

      // Add class information
      PdfFont contentFont = PdfStandardFont(PdfFontFamily.helvetica, 12);
      graphics.drawString(
        'Class: ${widget.classModel.name}',
        contentFont,
        bounds: const Rect.fromLTWH(0, 60, 500, 20),
      );
      graphics.drawString(
        'Code: ${widget.classModel.code}',
        contentFont,
        bounds: const Rect.fromLTWH(0, 80, 500, 20),
      );
      graphics.drawString(
        'Generated: ${DateTime.now().toFormattedString()}',
        contentFont,
        bounds: const Rect.fromLTWH(0, 100, 500, 20),
      );

      // Add Table
      PdfGrid grid = PdfGrid();
      grid.columns.add(count: 5);
      grid.headers.add(1);
      
      PdfGridRow header = grid.headers[0];
      header.cells[0].value = 'Student Name';
      header.cells[1].value = 'ID';
      header.cells[2].value = 'Present';
      header.cells[3].value = 'Absent';
      header.cells[4].value = 'Rate %';

      if (_reportData != null) {
        Map<String, Map<String, int>> studentStats =
            _reportData!['studentStats'] as Map<String, Map<String, int>>;

        studentStats.forEach((studentId, stats) {
          PdfGridRow row = grid.rows.add();
          row.cells[0].value = _studentNames[studentId] ?? studentId;
          row.cells[1].value = studentId;
          row.cells[2].value = stats['present'].toString();
          row.cells[3].value = stats['absent'].toString();
          double rate = (stats['present']! / stats['total']!) * 100;
          row.cells[4].value = '${rate.toStringAsFixed(1)}%';
        });
      }

      grid.draw(
          page: page, bounds: const Rect.fromLTWH(0, 130, 0, 0));

      List<int> bytes = await document.save();
      document.dispose();

      await saveAndLaunchFile(Uint8List.fromList(bytes), '${widget.classModel.code}_attendance_report.pdf');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('PDF report generated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _generateExcelReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      // Create Excel workbook
      final excel.Workbook workbook = excel.Workbook();
      final excel.Worksheet sheet = workbook.worksheets[0];

      // Add headers
      sheet.getRangeByName('A1').setText('Attendance Report');
      sheet.getRangeByName('A1').cellStyle.fontSize = 20;
      sheet.getRangeByName('A1').cellStyle.bold = true;

      sheet.getRangeByName('A3').setText('Class Name');
      sheet.getRangeByName('B3').setText(widget.classModel.name);
      sheet.getRangeByName('A4').setText('Class Code');
      sheet.getRangeByName('B4').setText(widget.classModel.code);
      sheet.getRangeByName('A5').setText('Generated Date');
      sheet.getRangeByName('B5').setText(DateTime.now().toFormattedString());

      // Add attendance data
      sheet.getRangeByName('A7').setText('Student Name');
      sheet.getRangeByName('B7').setText('Student ID');
      sheet.getRangeByName('C7').setText('Present');
      sheet.getRangeByName('D7').setText('Absent');
      sheet.getRangeByName('E7').setText('Total');
      sheet.getRangeByName('F7').setText('Attendance Rate');

      // Format headers
      final excel.Range headerRange = sheet.getRangeByName('A7:F7');
      headerRange.cellStyle.backColor = '#4472C4';
      headerRange.cellStyle.fontColor = '#FFFFFF';
      headerRange.cellStyle.bold = true;

      if (_reportData != null) {
        Map<String, Map<String, int>> studentStats =
            _reportData!['studentStats'] as Map<String, Map<String, int>>;

        int row = 8;
        studentStats.forEach((studentId, stats) {
          sheet.getRangeByName('A$row').setText(_studentNames[studentId] ?? studentId);
          sheet.getRangeByName('B$row').setText(studentId);
          sheet.getRangeByName('C$row').setNumber(stats['present']!.toDouble());
          sheet.getRangeByName('D$row').setNumber(stats['absent']!.toDouble());
          sheet.getRangeByName('E$row').setNumber(stats['total']!.toDouble());

          double attendanceRate = (stats['present']! / stats['total']!) * 100;
          sheet.getRangeByName('F$row').setNumber(attendanceRate);
          sheet.getRangeByName('F$row').numberFormat = '0.0"%';

          row++;
        });
      }

      // Auto fit columns
      for (int i = 1; i <= 6; i++) {
        sheet.autoFitColumn(i);
      }

      List<int> bytes = workbook.saveAsStream();
      workbook.dispose();

      await saveAndLaunchFile(Uint8List.fromList(bytes), '${widget.classModel.code}_attendance_report.xlsx');

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Excel report generated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating Excel: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  void _showSummary() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Attendance Summary'),
        content: SizedBox(
          width: double.maxFinite,
          child: _reportData == null
              ? const Center(child: CircularProgressIndicator())
              : _buildSummaryContent(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          TextButton(
            onPressed: () => _generatePDFReport(),
            child: const Text('Export PDF'),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryContent() {
    Map<String, Map<String, int>> studentStats =
        _reportData!['studentStats'] as Map<String, Map<String, int>>;
    int totalClasses = _reportData!['totalClasses'] as int;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Class Statistics',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text('Total Classes: $totalClasses'),
          Text('Total Students: ${studentStats.length}'),
          const SizedBox(height: 20),
          const Text(
            'Attendance Summary',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          ...studentStats.entries.map((entry) {
            String studentId = entry.key;
            Map<String, int> stats = entry.value;
            double attendanceRate = (stats['present']! / stats['total']!) * 100;
            String studentName = _studentNames[studentId] ?? studentId;

            return Card(
              margin: const EdgeInsets.only(bottom: 8.0),
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(studentName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(studentId, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Present: ${stats['present']}'),
                        Text('Absent: ${stats['absent']}'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: attendanceRate / 100,
                      backgroundColor: Colors.grey[300],
                    ),
                    Text('Rate: ${attendanceRate.toStringAsFixed(1)}%'),
                  ],
                ),
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  void _showDetailedReport() {
    // Similar to _showSummary but with more details
    _showSummary();
  }
}