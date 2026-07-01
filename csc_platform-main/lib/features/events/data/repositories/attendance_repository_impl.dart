import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/repositories/event_repository.dart';
import '../datasources/attendance_remote_datasource.dart';
import '../datasources/attendance_local_datasource.dart';

/// Implementation of AttendanceRepository with offline-first support
class AttendanceRepositoryImpl implements AttendanceRepository {
  final AttendanceRemoteDataSource remoteDataSource;
  final AttendanceLocalDataSource localDataSource;

  AttendanceRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, Attendance>> checkInWithQR({
    required String eventId,
    required String qrData,
  }) async {
    try {
      final attendance = await remoteDataSource.checkInWithQR(
        eventId: eventId,
        qrData: qrData,
      );
      await localDataSource.cacheAttendance(attendance);
      return Right(attendance);
    } on Exception catch (e) {
      // Queue for offline sync if network fails
      try {
        await localDataSource.queueOfflineCheckIn(
          eventId: eventId,
          checkInMethod: CheckInMethod.qrCode.toApiString(),
          checkInTime: DateTime.now(),
        );
        return Left(NetworkFailure(
          message: 'Check-in saved offline. Will sync when online.',
        ));
      } catch (_) {
        return Left(ServerFailure(message: e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, Attendance>> checkInManually({
    required String eventId,
  }) async {
    try {
      final attendance = await remoteDataSource.checkInManually(
        eventId: eventId,
      );
      await localDataSource.cacheAttendance(attendance);
      return Right(attendance);
    } on Exception catch (e) {
      // Queue for offline sync if network fails
      try {
        await localDataSource.queueOfflineCheckIn(
          eventId: eventId,
          checkInMethod: CheckInMethod.manual.toApiString(),
          checkInTime: DateTime.now(),
        );
        return Left(NetworkFailure(
          message: 'Check-in saved offline. Will sync when online.',
        ));
      } catch (_) {
        return Left(ServerFailure(message: e.toString()));
      }
    }
  }

  @override
  Future<Either<Failure, Attendance>> checkOut(String eventId) async {
    try {
      final attendance = await remoteDataSource.checkOut(eventId);
      await localDataSource.cacheAttendance(attendance);
      return Right(attendance);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Attendance?>> getMyAttendance(String eventId) async {
    try {
      final attendance = await remoteDataSource.getMyAttendance(eventId);
      if (attendance != null) {
        await localDataSource.cacheAttendance(attendance);
      }
      return Right(attendance);
    } on Exception catch (e) {
      // Try cached attendance
      try {
        final cachedAttendance = await localDataSource.getCachedAttendance(eventId);
        return Right(cachedAttendance);
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Attendance>>> getMyAttendanceHistory({
    required int page,
    required int limit,
  }) async {
    try {
      final records = await remoteDataSource.getMyAttendanceHistory(
        page: page,
        limit: limit,
      );
      
      if (page == 1) {
        await localDataSource.cacheAttendanceHistory(records);
      }
      
      return Right(records);
    } on Exception catch (e) {
      // Try cached history
      try {
        final cachedHistory = await localDataSource.getCachedAttendanceHistory();
        if (cachedHistory.isNotEmpty) {
          return Right(cachedHistory);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Attendance>>> syncOfflineAttendance(
    List<Map<String, dynamic>> offlineRecords,
  ) async {
    try {
      final synced = await remoteDataSource.syncOfflineAttendance(offlineRecords);
      
      // Clear synced records from local storage
      final syncedIds = synced.map((a) => a.id).toList();
      await localDataSource.clearSyncedCheckIns(syncedIds);
      
      return Right(synced);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Attendance>> recordStudentAttendance({
    required String eventId,
    required String studentIdNumber,
    required String qrData,
  }) async {
    try {
      final attendance = await remoteDataSource.recordStudentAttendance(
        eventId: eventId,
        studentIdNumber: studentIdNumber,
        qrData: qrData,
      );
      return Right(attendance);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
