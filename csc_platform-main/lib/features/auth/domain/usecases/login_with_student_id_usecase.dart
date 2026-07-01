import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/auth_result.dart';
import '../repositories/auth_repository.dart';

/// Login with student ID parameters
class LoginWithStudentIdParams {
  final String studentId;
  final String password;

  const LoginWithStudentIdParams({
    required this.studentId,
    required this.password,
  });
}

/// Use case for user login with student ID
class LoginWithStudentIdUseCase {
  final AuthRepository repository;

  LoginWithStudentIdUseCase(this.repository);

  Future<Either<Failure, AuthResult>> call(LoginWithStudentIdParams params) {
    return repository.loginWithStudentId(
      studentId: params.studentId,
      password: params.password,
    );
  }
}
