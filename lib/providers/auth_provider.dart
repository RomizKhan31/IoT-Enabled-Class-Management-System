import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:flutter/foundation.dart';
import 'package:class_management_system/services/auth_service.dart';
import 'package:class_management_system/services/database_service.dart';
import 'package:class_management_system/models/user_model.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  final DatabaseService _databaseService = DatabaseService();
  UserModel? _user;
  bool _isLoading = true;
  String? _errorMessage;
  StreamSubscription<UserModel?>? _userSubscription;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _user != null;
  String? get errorMessage => _errorMessage;

  AuthProvider() {
    _init();
  }

  Future<void> _init() async {
    await checkCurrentUser();
    _isLoading = false;
    notifyListeners();
  }

  void _setupUserListener(String userId) {
    _userSubscription?.cancel();
    _userSubscription = _databaseService.getUserStream(userId).listen((updatedUser) {
      if (updatedUser != null) {
        _user = updatedUser;
        notifyListeners();
      }
    });
  }

  Future<void> checkCurrentUser() async {
    try {
      _user = await _authService.getCurrentUser();
      if (_user != null) {
        _setupUserListener(_user!.uid);
      }
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to check current user: $e';
      _user = null;
    } finally {
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      UserModel? user = await _authService.signIn(email, password);

      if (user != null) {
        _user = user;
        _setupUserListener(_user!.uid);
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Invalid email or password';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Sign in failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? department,
    String? studentId,
    String? instructorId,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      UserModel? user = await _authService.signUp(
        email,
        password,
        name,
        role,
        department,
        studentId,
        instructorId,
      );

      if (user != null) {
        _user = user;
        _setupUserListener(_user!.uid);
        _isLoading = false;
        _errorMessage = null;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Registration failed. Email may already exist.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } on FirebaseAuthException catch (e) {
      _errorMessage = 'Registration failed: ${e.message}';
      _isLoading = false;
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    try {
      await _userSubscription?.cancel();
      _userSubscription = null;
      await _authService.signOut();
      _user = null;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Sign out failed: $e';
    } finally {
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _userSubscription?.cancel();
    super.dispose();
  }
}