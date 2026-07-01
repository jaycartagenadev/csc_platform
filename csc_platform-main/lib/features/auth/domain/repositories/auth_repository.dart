import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/user.dart';
import '../entities/auth_result.dart';

/// Authentication repository interface
abstract class AuthRepository {
  /// Login with email and password
  Future<Either<Failure, AuthResult>> login({
    required String email,
    required String password,
  });

  /// Login with student ID and password
  Future<Either<Failure, AuthResult>> loginWithStudentId({
    required String studentId,
    required String password,
  });

  /// Logout current user
  Future<Either<Failure, void>> logout();

  /// Get current authenticated user
  Future<Either<Failure, User>> getCurrentUser();

  /// Refresh authentication token
  Future<Either<Failure, AuthResult>> refreshToken();

  /// Check if user is authenticated
  Future<bool> isAuthenticated();

  /// Get cached credentials for offline login
  Future<Either<Failure, AuthResult>> getCachedCredentials();
}
