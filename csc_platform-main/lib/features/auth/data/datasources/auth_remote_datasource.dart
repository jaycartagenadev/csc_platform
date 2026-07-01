import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/errors/exceptions.dart';
import '../models/auth_result_model.dart';
import '../models/user_model.dart';

/// Remote data source interface for authentication using Firestore
abstract class AuthRemoteDataSource {
  Future<AuthResultModel> login({
    required String email,
    required String password,
  });

  Future<AuthResultModel> loginWithStudentId({
    required String studentId,
    required String password,
  });

  Future<void> logout();

  Future<UserModel> getCurrentUser();

  Future<AuthResultModel> refreshToken(String refreshToken);

  /// Check if user is currently logged in
  bool isLoggedIn();

  /// Get current user (sync)
  UserModel? get currentUser;

  /// Stream of auth state changes
  Stream<UserModel?> get authStateChanges;

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email);

  /// Update user profile in Firestore
  Future<void> updateUserProfile(UserModel user);
}

/// Implementation of AuthRemoteDataSource using Firestore for credential checking
class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final FirebaseFirestore _firestore;
  
  // In-memory session storage
  UserModel? _currentUser;
  final StreamController<UserModel?> _authStateController = StreamController<UserModel?>.broadcast();
  
  // SharedPreferences key for persisting user ID
  static const String _userIdKey = 'current_user_id';
  static const String _sessionTokenKey = 'session_token';

  AuthRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance {
    // Try to restore session on initialization
    _restoreSession();
  }
  
  /// Restore session from SharedPreferences
  Future<void> _restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString(_userIdKey);
      if (userId != null && userId.isNotEmpty) {
        final userDoc = await _firestore.collection('users').doc(userId).get();
        if (userDoc.exists) {
          _currentUser = UserModel.fromFirestore(userDoc);
          _authStateController.add(_currentUser);
        } else {
          // User doc doesn't exist, clear stored session
          await prefs.remove(_userIdKey);
          await prefs.remove(_sessionTokenKey);
          _currentUser = null;
          _authStateController.add(null);
        }
      }
    } catch (e) {
      // Silent fail - user will need to log in again
      _currentUser = null;
      _authStateController.add(null);
    }
  }

  @override
  UserModel? get currentUser => _currentUser;

  @override
  Stream<UserModel?> get authStateChanges => _authStateController.stream;

  @override
  bool isLoggedIn() => _currentUser != null;

  @override
  Future<AuthResultModel> login({
    required String email,
    required String password,
  }) async {
    try {
      // Query Firestore for user with matching email
      final userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.toLowerCase().trim())
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        throw const UnauthorizedException(message: 'No user found with this email');
      }

      final userDoc = userQuery.docs.first;
      final userData = userDoc.data();

      // Check password - stored as plaintext or hashed
      final storedPassword = userData['password'] as String?;
      if (storedPassword == null) {
        throw const UnauthorizedException(message: 'Account setup incomplete');
      }

      // Check if password matches (support both plain and hashed)
      final passwordMatches = _verifyPassword(password, storedPassword);
      if (!passwordMatches) {
        throw const UnauthorizedException(message: 'Incorrect password');
      }

      // Create user model from Firestore document
      final user = UserModel.fromFirestore(userDoc);

      // Store session
      await _saveSession(user.id);

      // Update current user
      _currentUser = user;
      _authStateController.add(_currentUser);

      // Update last login in Firestore
      await _updateLastLogin(user.id);

      // Generate a simple session token
      final sessionToken = _generateSessionToken(user.id);

      return AuthResultModel(
        user: user,
        accessToken: sessionToken,
        refreshToken: sessionToken,
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );
    } catch (e) {
      if (e is UnauthorizedException) {
        rethrow;
      }
      throw UnauthorizedException(message: 'Login failed: ${e.toString()}');
    }
  }

  @override
  Future<AuthResultModel> loginWithStudentId({
    required String studentId,
    required String password,
  }) async {
    try {
      // Query Firestore for user with matching ID number
      final userQuery = await _firestore
          .collection('users')
          .where('idNumber', isEqualTo: studentId.trim())
          .limit(1)
          .get();

      if (userQuery.docs.isEmpty) {
        throw UnauthorizedException(message: 'No user found with ID number: $studentId');
      }

      final userDoc = userQuery.docs.first;
      final userData = userDoc.data();

      // Check password
      final storedPassword = userData['password'] as String?;
      if (storedPassword == null) {
        throw const UnauthorizedException(message: 'Account setup incomplete');
      }

      // Verify password
      final passwordMatches = _verifyPassword(password, storedPassword);
      if (!passwordMatches) {
        throw const UnauthorizedException(message: 'Incorrect password');
      }

      // Create user model from Firestore document
      final user = UserModel.fromFirestore(userDoc);

      // Store session
      await _saveSession(user.id);

      // Update current user
      _currentUser = user;
      _authStateController.add(_currentUser);

      // Update last login in Firestore
      await _updateLastLogin(user.id);

      // Generate session token
      final sessionToken = _generateSessionToken(user.id);

      return AuthResultModel(
        user: user,
        accessToken: sessionToken,
        refreshToken: sessionToken,
        expiresAt: DateTime.now().add(const Duration(days: 30)),
      );
    } catch (e) {
      if (e is UnauthorizedException) {
        rethrow;
      }
      throw UnauthorizedException(message: 'Login failed: ${e.toString()}');
    }
  }

  @override
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userIdKey);
    await prefs.remove(_sessionTokenKey);
    
    _currentUser = null;
    _authStateController.add(null);
  }

  @override
  Future<UserModel> getCurrentUser() async {
    if (_currentUser != null) {
      return _currentUser!;
    }

    // Try to restore from SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_userIdKey);
    
    if (userId == null || userId.isEmpty) {
      throw const UnauthorizedException(message: 'No user logged in');
    }

    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      throw const UnauthorizedException(message: 'User not found');
    }

    _currentUser = UserModel.fromFirestore(userDoc);
    _authStateController.add(_currentUser);
    
    return _currentUser!;
  }

  @override
  Future<AuthResultModel> refreshToken(String refreshToken) async {
    // For Firestore-based auth, just get the current user again
    final user = await getCurrentUser();
    
    final sessionToken = _generateSessionToken(user.id);

    return AuthResultModel(
      user: user,
      accessToken: sessionToken,
      refreshToken: sessionToken,
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    // Check if user exists
    final userQuery = await _firestore
        .collection('users')
        .where('email', isEqualTo: email.toLowerCase().trim())
        .limit(1)
        .get();

    if (userQuery.docs.isEmpty) {
      throw const UnauthorizedException(message: 'No user found with this email');
    }

    // In a real app, you would send an email here
    // For now, just acknowledge the request
    // You could integrate with a service like SendGrid or use Firebase Functions
  }

  @override
  Future<void> updateUserProfile(UserModel user) async {
    if (_currentUser == null) {
      throw const UnauthorizedException(message: 'No user logged in');
    }

    // Update Firestore user document
    await _firestore
        .collection('users')
        .doc(_currentUser!.id)
        .update(user.toFirestore());

    // Update local cache
    _currentUser = user;
    _authStateController.add(_currentUser);
  }

  /// Save session to SharedPreferences
  Future<void> _saveSession(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userIdKey, userId);
    await prefs.setString(_sessionTokenKey, _generateSessionToken(userId));
  }

  /// Update last login timestamp in Firestore
  Future<void> _updateLastLogin(String uid) async {
    try {
      await _firestore
          .collection('users')
          .doc(uid)
          .update({
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      // Non-critical, ignore errors
    }
  }

  /// Verify password - supports both plain text and hashed passwords
  bool _verifyPassword(String inputPassword, String storedPassword) {
    // First try plain text comparison
    if (inputPassword == storedPassword) {
      return true;
    }
    
    // Try SHA256 hash comparison
    final inputHash = sha256.convert(utf8.encode(inputPassword)).toString();
    if (inputHash == storedPassword) {
      return true;
    }
    
    // Try MD5 hash comparison (legacy)
    final inputMd5 = md5.convert(utf8.encode(inputPassword)).toString();
    if (inputMd5 == storedPassword) {
      return true;
    }
    
    return false;
  }

  /// Generate a simple session token
  String _generateSessionToken(String userId) {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    final data = '$userId:$timestamp';
    return sha256.convert(utf8.encode(data)).toString();
  }
}
