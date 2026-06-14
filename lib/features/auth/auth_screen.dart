import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/utils/extensions.dart';
import '../../core/constants/app_constants.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _instructorIdController = TextEditingController();
  final _departmentController = TextEditingController();

  String _selectedRole = 'student';

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    _studentIdController.dispose();
    _instructorIdController.dispose();
    _departmentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: AppConstants.primaryGradient,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppConstants.spacingLg),
              child: Card(
                elevation: AppConstants.elevationLg,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                ),
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 500),
                  padding: const EdgeInsets.all(AppConstants.spacingXl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Header Icon
                      Container(
                        padding: const EdgeInsets.all(AppConstants.spacingMd),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: AppConstants.primaryGradient,
                          ),
                          borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 64,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppConstants.spacingLg),
                      
                      // Title
                      Text(
                        isLogin ? 'Welcome Back' : 'Create Account',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppConstants.textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppConstants.spacingSm),
                      
                      // Subtitle
                      Text(
                        isLogin
                            ? 'Sign in to continue your learning journey'
                            : 'Join us to manage your classes efficiently',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppConstants.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppConstants.spacingXl),
                      
                      // Form
                      Form(
                        key: _formKey,
                        child: Column(
                          children: [
                            if (!isLogin) ...[ 
                              // Name Field
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(
                                  labelText: 'Full Name',
                                  prefixIcon: Icon(Icons.person_rounded),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Please enter your name';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: AppConstants.spacingMd),
                              
                              // Role Selection with Cards
                              Text(
                                'Select Your Role',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: AppConstants.spacingSm),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildRoleCard(
                                      'student',
                                      Icons.school_rounded,
                                      'Student',
                                    ),
                                  ),
                                  const SizedBox(width: AppConstants.spacingMd),
                                  Expanded(
                                    child: _buildRoleCard(
                                      'instructor',
                                      Icons.person_rounded,
                                      'Instructor',
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppConstants.spacingMd),
                              
                              // ID Field based on role
                              if (_selectedRole == 'student')
                                TextFormField(
                                  controller: _studentIdController,
                                  decoration: const InputDecoration(
                                    labelText: 'Student ID',
                                    prefixIcon: Icon(Icons.badge_rounded),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter student ID';
                                    }
                                    return null;
                                  },
                                ),
                              if (_selectedRole == 'instructor')
                                TextFormField(
                                  controller: _instructorIdController,
                                  decoration: const InputDecoration(
                                    labelText: 'Instructor ID',
                                    prefixIcon: Icon(Icons.badge_rounded),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter instructor ID';
                                    }
                                    return null;
                                  },
                                ),
                              const SizedBox(height: AppConstants.spacingMd),
                              
                              // Department Field
                              TextFormField(
                                controller: _departmentController,
                                decoration: const InputDecoration(
                                  labelText: 'Department (Optional)',
                                  prefixIcon: Icon(Icons.business_rounded),
                                ),
                              ),
                              const SizedBox(height: AppConstants.spacingMd),
                            ],
                            
                            // Email Field
                            TextFormField(
                              controller: _emailController,
                              decoration: const InputDecoration(
                                labelText: 'Email',
                                prefixIcon: Icon(Icons.email_rounded),
                              ),
                              keyboardType: TextInputType.emailAddress,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter email';
                                }
                                if (!value.contains('@')) {
                                  return 'Please enter a valid email';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            
                            // Password Field
                            TextFormField(
                              controller: _passwordController,
                              decoration: const InputDecoration(
                                labelText: 'Password',
                                prefixIcon: Icon(Icons.lock_rounded),
                              ),
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter password';
                                }
                                if (value.length < 6) {
                                  return 'Password must be at least 6 characters';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: AppConstants.spacingXl),
                            
                            // Submit Button
                            Consumer<AuthProvider>(
                              builder: (context, authProvider, child) {
                                return Container(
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
                                    onPressed: authProvider.isLoading
                                        ? null
                                        : () async {
                                      if (_formKey.currentState!.validate()) {
                                        bool success;
                                        if (isLogin) {
                                          success = await authProvider.signIn(
                                            _emailController.text,
                                            _passwordController.text,
                                          );
                                        } else {
                                          success = await authProvider.signUp(
                                            email: _emailController.text,
                                            password: _passwordController.text,
                                            name: _nameController.text,
                                            role: _selectedRole,
                                            department: _departmentController.text,
                                            studentId: _studentIdController.text,
                                            instructorId: _instructorIdController.text,
                                          );
                                        }

                                        if (!success && context.mounted) {
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                isLogin
                                                    ? 'Login failed. Please check credentials.'
                                                    : 'Registration failed. Email may already exist.',
                                              ),
                                              backgroundColor: AppConstants.errorRed,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.transparent,
                                      shadowColor: Colors.transparent,
                                      minimumSize: const Size(double.infinity, 50),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: AppConstants.spacingMd,
                                      ),
                                    ),
                                    child: authProvider.isLoading
                                        ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                        : Text(
                                      isLogin ? 'Sign In' : 'Create Account',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(height: AppConstants.spacingMd),
                            
                            // Toggle Login/Register
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  isLogin = !isLogin;
                                });
                              },
                              child: Text(
                                isLogin
                                    ? 'Don\'t have an account? Create one'
                                    : 'Already have an account? Sign in',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(String role, IconData icon, String label) {
    final isSelected = _selectedRole == role;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedRole = role;
        });
      },
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.spacingMd),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? AppConstants.primaryBlue : AppConstants.borderGray,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          color: isSelected 
              ? AppConstants.primaryBlue.withOpacity(0.1) 
              : Colors.transparent,
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? AppConstants.primaryBlue : AppConstants.textSecondary,
            ),
            const SizedBox(height: AppConstants.spacingSm),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? AppConstants.primaryBlue : AppConstants.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}