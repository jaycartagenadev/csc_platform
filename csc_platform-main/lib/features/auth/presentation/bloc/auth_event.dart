import 'package:equatable/equatable.dart';

/// Authentication events
abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Check authentication status
class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

/// Login event
class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({
    required this.email,
    required this.password,
  });

  @override
  List<Object?> get props => [email, password];
}

/// Login with student ID event
class AuthLoginWithStudentIdRequested extends AuthEvent {
  final String studentId;
  final String password;

  const AuthLoginWithStudentIdRequested({
    required this.studentId,
    required this.password,
  });

  @override
  List<Object?> get props => [studentId, password];
}

/// Logout event
class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Guest login event
class AuthGuestLoginRequested extends AuthEvent {
  const AuthGuestLoginRequested();
}

/// Refresh token event
class AuthRefreshRequested extends AuthEvent {
  const AuthRefreshRequested();
}
