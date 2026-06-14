import 'package:flutter/material.dart';

class AppConstants {
  static const String appName = 'Class Attendance System';

  // Firebase collections
  static const String usersCollection = 'users';
  static const String classesCollection = 'classes';
  static const String attendanceCollection = 'attendance';

  // User roles
  static const String roleInstructor = 'instructor';
  static const String roleStudent = 'student';

  // Attendance status
  static const String statusPresent = 'present';
  static const String statusAbsent = 'absent';
  static const String statusLate = 'late';

  // Shared preferences keys
  static const String prefUserEmail = 'user_email';
  static const String prefUserRole = 'user_role';
  static const String prefIsLoggedIn = 'is_logged_in';

  // ============ THEME COLORS ============
  
  // Primary Colors - Deep Educational Blues
  static const Color primaryBlue = Color(0xFF1E3A8A); // Deep blue
  static const Color primaryTeal = Color(0xFF0891B2); // Teal accent
  static const Color primaryLight = Color(0xFF3B82F6); // Lighter blue
  
  // Accent Colors - Warm Academic Tones
  static const Color accentOrange = Color(0xFFEA580C); // Vibrant orange
  static const Color accentGold = Color(0xFFF59E0B); // Academic gold
  
  // Status Colors
  static const Color successGreen = Color(0xFF10B981); // Present/Success
  static const Color warningAmber = Color(0xFFF59E0B); // Late/Warning
  static const Color errorRed = Color(0xFFEF4444); // Absent/Error
  
  // Neutral Grays - Professional Slate Tones
  static const Color backgroundLight = Color(0xFFF8FAFC); // Very light gray
  static const Color surfaceLight = Color(0xFFFFFFFF); // White
  static const Color borderGray = Color(0xFFE2E8F0); // Light border
  static const Color textSecondary = Color(0xFF64748B); // Medium gray text
  static const Color textPrimary = Color(0xFF1E293B); // Dark text
  
  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF1E3A8A),
    Color(0xFF0891B2),
  ];
  
  static const List<Color> accentGradient = [
    Color(0xFFEA580C),
    Color(0xFFF59E0B),
  ];
  
  // ============ SPACING & SIZING ============
  
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 16.0;
  static const double spacingLg = 24.0;
  static const double spacingXl = 32.0;
  static const double spacingXxl = 48.0;
  
  // ============ BORDER RADIUS ============
  
  static const double radiusSm = 8.0;
  static const double radiusMd = 12.0;
  static const double radiusLg = 16.0;
  static const double radiusXl = 24.0;
  
  // ============ ELEVATION ============
  
  static const double elevationSm = 2.0;
  static const double elevationMd = 4.0;
  static const double elevationLg = 8.0;
}
