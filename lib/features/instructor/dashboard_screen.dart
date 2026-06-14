import 'package:flutter/material.dart';
import '../../models/class_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_service.dart';
import 'package:provider/provider.dart';
import '../../core/utils/extensions.dart';
import '../../core/constants/app_constants.dart';
import 'create_class_screen.dart';
import 'class_detail_screen.dart';
import '../shared/profiles_screen.dart';

class InstructorDashboard extends StatefulWidget {
  const InstructorDashboard({super.key});

  @override
  State<InstructorDashboard> createState() => _InstructorDashboardState();
}

class _InstructorDashboardState extends State<InstructorDashboard> {
  final DatabaseService _databaseService = DatabaseService();

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Instructor Dashboard'),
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
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
       // backgroundColor: Colors.green,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const CreateClassScreen(),
            ),
          );
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Create Class'),
        elevation: AppConstants.elevationMd,
      ),
      body: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          final user = authProvider.user;
          if (user == null) {
            return const Center(child: Text('User not found. Please log in again.'));
          }

          return StreamBuilder<List<ClassModel>>(
            stream: _databaseService.getInstructorClassesStream(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }

              final classes = snapshot.data ?? [];

              if (classes.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingXl),
                        decoration: BoxDecoration(
                          color: AppConstants.primaryBlue.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.class_rounded,
                          size: 80,
                          color: AppConstants.primaryBlue,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingLg),
                      Text(
                        'No classes yet',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: AppConstants.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      Text(
                        'Create your first class to get started',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppConstants.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingXl),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const CreateClassScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Create Class'),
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
                onRefresh: () async => setState(() {}),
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
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ClassDetailScreen(
                                classModel: classModel,
                              ),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                        child: Padding(
                          padding: const EdgeInsets.all(AppConstants.spacingMd),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppConstants.spacingMd),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: AppConstants.primaryGradient,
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
                                        const Icon(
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
                                          const Icon(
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
                                    const SizedBox(height: AppConstants.spacingSm),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppConstants.spacingSm,
                                        vertical: AppConstants.spacingXs,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppConstants.primaryBlue.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.people_rounded,
                                            size: 14,
                                            color: AppConstants.primaryBlue,
                                          ),
                                          const SizedBox(width: AppConstants.spacingXs),
                                          Text(
                                            '${classModel.studentIds.length} Students',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: AppConstants.primaryBlue,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              PopupMenuButton<String>(
                                icon: const Icon(
                                  Icons.more_vert_rounded,
                                  color: AppConstants.textSecondary,
                                ),
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => CreateClassScreen(
                                          classToEdit: classModel,
                                        ),
                                      ),
                                    );
                                  } else if (value == 'delete') {
                                    bool? confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Class'),
                                        content: Text(
                                          'Are you sure you want to delete "${classModel.name}"? This action cannot be undone.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            style: TextButton.styleFrom(
                                              foregroundColor: AppConstants.errorRed,
                                            ),
                                            child: const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirm == true && mounted) {
                                      try {
                                        await _databaseService.deleteClass(classModel.id);
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Class deleted successfully'),
                                              backgroundColor: AppConstants.successGreen,
                                            ),
                                          );
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Error deleting class: $e'),
                                              backgroundColor: AppConstants.errorRed,
                                            ),
                                          );
                                        }
                                      }
                                    }
                                  }
                                },
                                itemBuilder: (context) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit_rounded, size: 20),
                                        SizedBox(width: AppConstants.spacingSm),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.delete_rounded,
                                          size: 20,
                                          color: AppConstants.errorRed,
                                        ),
                                        SizedBox(width: AppConstants.spacingSm),
                                        Text(
                                          'Delete',
                                          style: TextStyle(color: AppConstants.errorRed),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}