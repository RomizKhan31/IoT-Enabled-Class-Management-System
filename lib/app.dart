import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // IMPORTANT: Add this
import 'features/auth/auth_screen.dart';
import 'features/instructor/dashboard_screen.dart';
import 'features/student/student_dashboard.dart';
import 'providers/auth_provider.dart';
import 'splash_screen.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, child) {
        // Show splash screen while loading
        if (authProvider.isLoading) {
          return const SplashScreen();
        }

        // If no user is logged in, show auth screen
        if (authProvider.user == null) {
          return const AuthScreen();
        }

        // Check user role and redirect accordingly
        if (authProvider.user!.role == 'instructor') {
          return const InstructorDashboard();
        } else if (authProvider.user!.role == 'student') {
          return const StudentDashboard();
        }

        // Default fallback (should not happen)
        return const AuthScreen();
      },
    );
  }
}