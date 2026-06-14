import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_service.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_constants.dart';
import 'dashboard_screen.dart';

class CreateClassScreen extends StatefulWidget {
  final ClassModel? classToEdit;

  const CreateClassScreen({
    super.key,
    this.classToEdit,
  });

  @override
  State<CreateClassScreen> createState() => _CreateClassScreenState();
}

class _CreateClassScreenState extends State<CreateClassScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _codeController = TextEditingController();
  final _departmentController = TextEditingController();
  final _roomController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.classToEdit != null) {
      _nameController.text = widget.classToEdit!.name;
      _codeController.text = widget.classToEdit!.code;
      _departmentController.text = widget.classToEdit!.department ?? '';
      _roomController.text = widget.classToEdit!.room ?? '';
      _selectedDate = widget.classToEdit!.schedule;
      _selectedTime = TimeOfDay.fromDateTime(widget.classToEdit!.schedule);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _departmentController.dispose();
    _roomController.dispose();
    super.dispose();
  }

  Future<void> _createClass() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);

        DateTime schedule = DateTime(
          _selectedDate.year,
          _selectedDate.month,
          _selectedDate.day,
          _selectedTime.hour,
          _selectedTime.minute,
        );

        if (widget.classToEdit != null) {
          // Update existing class
          ClassModel classModel = ClassModel(
            id: widget.classToEdit!.id,
            name: _nameController.text,
            code: _codeController.text,
            instructorId: widget.classToEdit!.instructorId,
            department: _departmentController.text.isEmpty
                ? null
                : _departmentController.text,
            schedule: schedule,
            room: _roomController.text.isEmpty ? null : _roomController.text,
            studentIds: widget.classToEdit!.studentIds,
            createdAt: widget.classToEdit!.createdAt,
          );

          await _databaseService.updateClass(classModel);
        } else {
          // Create new class
          ClassModel classModel = ClassModel(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            name: _nameController.text,
            code: _codeController.text,
            instructorId: authProvider.user!.uid,
            department: _departmentController.text.isEmpty
                ? null
                : _departmentController.text,
            schedule: schedule,
            room: _roomController.text.isEmpty ? null : _roomController.text,
            studentIds: [],
            createdAt: DateTime.now(),
          );

          await _databaseService.createClass(classModel);
        }

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.classToEdit != null 
                  ? 'Class updated successfully' 
                  : 'Class created successfully'),
              backgroundColor: AppConstants.successGreen,
            ),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const InstructorDashboard(),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.classToEdit != null 
                  ? 'Error updating class: $e'
                  : 'Error creating class: $e'),
              backgroundColor: AppConstants.errorRed,
            ),
          );
        }
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.classToEdit != null ? 'Edit Class' : 'Create New Class'),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: AppConstants.primaryGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spacingLg),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Card
              Card(
                elevation: 0,
                color: AppConstants.primaryBlue.withOpacity(0.1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingSm),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryBlue,
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                        ),
                        child: const Icon(
                          Icons.class_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppConstants.spacingMd),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Class Information',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppConstants.primaryBlue,
                              ),
                            ),
                            Text(
                              'Fill in the details below',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppConstants.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingLg),
              
              // Class Name
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Class Name',
                  prefixIcon: Icon(Icons.class_rounded),
                  hintText: 'e.g., Introduction to Computer Science',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter class name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppConstants.spacingMd),
              
              // Class Code
              TextFormField(
                controller: _codeController,
                decoration: const InputDecoration(
                  labelText: 'Class Code',
                  prefixIcon: Icon(Icons.code_rounded),
                  hintText: 'e.g., CS101',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter class code';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppConstants.spacingMd),
              
              // Department
              TextFormField(
                controller: _departmentController,
                decoration: const InputDecoration(
                  labelText: 'Department (Optional)',
                  prefixIcon: Icon(Icons.business_rounded),
                  hintText: 'e.g., Computer Science',
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              
              // Room Number
              TextFormField(
                controller: _roomController,
                decoration: const InputDecoration(
                  labelText: 'Room Number (Optional)',
                  prefixIcon: Icon(Icons.room_rounded),
                  hintText: 'e.g., Room 301',
                ),
              ),
              const SizedBox(height: AppConstants.spacingXl),
              
              // Schedule Card
              Card(
                elevation: AppConstants.elevationSm,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spacingMd),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(AppConstants.spacingSm),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: AppConstants.accentGradient,
                              ),
                              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                            ),
                            child: const Icon(
                              Icons.schedule_rounded,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingSm),
                          Text(
                            'Class Schedule',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spacingMd),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final DateTime? pickedDate =
                                await showDatePicker(
                                  context: context,
                                  initialDate: _selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                                );
                                if (pickedDate != null) {
                                  setState(() {
                                    _selectedDate = pickedDate;
                                  });
                                }
                              },
                              icon: const Icon(Icons.calendar_today_rounded),
                              label: Text(
                                '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppConstants.spacingMd,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppConstants.spacingMd),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final TimeOfDay? pickedTime =
                                await showTimePicker(
                                  context: context,
                                  initialTime: _selectedTime,
                                );
                                if (pickedTime != null) {
                                  setState(() {
                                    _selectedTime = pickedTime;
                                  });
                                }
                              },
                              icon: const Icon(Icons.access_time_rounded),
                              label: Text(
                                _selectedTime.format(context),
                              ),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppConstants.spacingMd,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingSm),
                        decoration: BoxDecoration(
                          color: AppConstants.backgroundLight,
                          borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                        ),
                        child: Text(
                          'Selected: ${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year} at ${_selectedTime.format(context)}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppConstants.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingXl),
              
              // Create Button
              Container(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppConstants.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  boxShadow: [
                    BoxShadow(
                      color: AppConstants.primaryBlue.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _createClass,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.spacingMd,
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                      : Text(
                    widget.classToEdit != null ? 'Update Class' : 'Create Class',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}