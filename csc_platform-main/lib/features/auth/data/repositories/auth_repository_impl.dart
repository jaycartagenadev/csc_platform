import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/auth_result.dart';
import '../../domain/entities/user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

/// Implementation of AuthRepository
class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, AuthResult>> login({
    required String email,
    required String password,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final result = await remoteDataSource.login(
          email: email,
          password: password,
        );
        await localDataSource.cacheAuthResult(result);
        return Right(result);
      } on UnauthorizedException {
        return const Left(InvalidCredentialsFailure());
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      // Try offline login with cached credentials
      return getCachedCredentials();
    }
  }

  @override
  Future<Either<Failure, AuthResult>> loginWithStudentId({
    required String studentId,
    required String password,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final result = await remoteDataSource.loginWithStudentId(
          studentId: studentId,
          password: password,
        );
        await localDataSource.cacheAuthResult(result);
        return Right(result);
      } on UnauthorizedException {
        return const Left(InvalidCredentialsFailure());
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      return getCachedCredentials();
    }
  }

  @override
  Future<Either<Failure, void>> logout() async {
    try {
      if (await networkInfo.isConnected) {
        await remoteDataSource.logout();
      }
      await localDataSource.clearCache();
      return const Right(null);
    } on AppException catch (e) {
      await localDataSource.clearCache();
      return Left(ServerFailure(message: e.message));
    }
  }

  @override
  Future<Either<Failure, User>> getCurrentUser() async {
    if (await networkInfo.isConnected) {
      try {
        final user = await remoteDataSource.getCurrentUser();
        await localDataSource.cacheUser(user);
        return Right(user);
      } on UnauthorizedException {
        return const Left(SessionExpiredFailure());
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      final cachedUser = await localDataSource.getCachedUser();
      if (cachedUser != null) {
        return Right(cachedUser);
      }
      return const Left(CacheFailure(message: 'No cached user data'));
    }
  }

  @override
  Future<Either<Failure, AuthResult>> refreshToken() async {
    try {
      final refreshToken = await localDataSource.getRefreshToken();
      if (refreshToken == null) {
        return const Left(SessionExpiredFailure());
      }

      final result = await remoteDataSource.refreshToken(refreshToken);
      await localDataSource.cacheAuthResult(result);
      return Right(result);
    } on UnauthorizedException {
      await localDataSource.clearCache();
      return const Left(SessionExpiredFailure());
    } on AppException catch (e) {
      return Left(ServerFailure(message: e.message));
    }
  }

  @override
  Future<bool> isAuthenticated() async {
    return localDataSource.isAuthenticated();
  }

  @override
  Future<Either<Failure, AuthResult>> getCachedCredentials() async {
    final cached = await localDataSource.getCachedAuthResult();
    if (cached != null) {
      return Right(cached);
    }
    return const Left(CacheFailure(message: 'No cached credentials'));
  }
}
