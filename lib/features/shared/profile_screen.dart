import 'package:class_management_system/core/utils/extensions.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/constants/app_constants.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) {
      return const Center(child: Text('No user data'));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Profile Picture with Gradient Border
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: AppConstants.primaryGradient,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: CircleAvatar(
                  radius: 56,
                  backgroundColor: user.role == 'instructor'
                      ? AppConstants.primaryBlue.withOpacity(0.1)
                      : AppConstants.primaryTeal.withOpacity(0.1),
                  child: Icon(
                    user.role == 'instructor'
                        ? Icons.person_rounded
                        : Icons.school_rounded,
                    size: 56,
                    color: user.role == 'instructor'
                        ? AppConstants.primaryBlue
                        : AppConstants.primaryTeal,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            
            // User Name
            Text(
              user.name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppConstants.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.spacingSm),
            
            // User Role Chip
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spacingMd,
                vertical: AppConstants.spacingSm,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: user.role == 'instructor'
                      ? AppConstants.primaryGradient
                      : [AppConstants.primaryTeal, AppConstants.primaryLight],
                ),
                borderRadius: BorderRadius.circular(AppConstants.radiusXl),
              ),
              child: Text(
                user.role.capitalize(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingXl),
            
            // User Info Card
            Card(
              elevation: AppConstants.elevationMd,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spacingLg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(AppConstants.spacingSm),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: AppConstants.primaryGradient,
                            ),
                            borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                          ),
                          child: const Icon(
                            Icons.info_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppConstants.spacingSm),
                        Text(
                          'Personal Information',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spacingMd),
                    _infoRow('Email', user.email, Icons.email_rounded),
                    if (user.studentId != null)
                      _infoRow('Student ID', user.studentId!, Icons.badge_rounded),
                    if (user.instructorId != null)
                      _infoRow('Instructor ID', user.instructorId!, Icons.badge_rounded),
                    if (user.department != null)
                      _infoRow('Department', user.department!, Icons.business_rounded),
                    if (user.createdAt != null)
                      _infoRow(
                        'Member Since',
                        '${user.createdAt!.day}/${user.createdAt!.month}/${user.createdAt!.year}',
                        Icons.calendar_today_rounded,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingXl),
            
            // Logout Button
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                  boxShadow: [
                    BoxShadow(
                      color: AppConstants.errorRed.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  onPressed: () async {
                    bool confirm = await showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppConstants.spacingSm),
                              decoration: BoxDecoration(
                                color: AppConstants.errorRed.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(AppConstants.radiusSm),
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                color: AppConstants.errorRed,
                              ),
                            ),
                            const SizedBox(width: AppConstants.spacingSm),
                            const Text('Logout'),
                          ],
                        ),
                        content: const Text('Are you sure you want to logout?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancel'),
                          ),
                          ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppConstants.errorRed,
                            ),
                            child: const Text('Logout'),
                          ),
                        ],
                      ),
                    );

                    if (confirm == true) {
                      await authProvider.signOut();
                    }
                  },
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Logout'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.errorRed,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: AppConstants.spacingMd,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppConstants.spacingSm),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppConstants.spacingSm),
            decoration: BoxDecoration(
              color: AppConstants.primaryBlue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusSm),
            ),
            child: Icon(
              icon,
              color: AppConstants.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: AppConstants.spacingMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppConstants.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    color: AppConstants.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}