import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/attendance.dart';
import '../repositories/event_repository.dart';

/// Use case for officers to record student attendance by scanning QR code
class RecordStudentAttendanceUseCase {
  final AttendanceRepository repository;

  RecordStudentAttendanceUseCase(this.repository);

  Future<Either<Failure, Attendance>> call(
    RecordStudentAttendanceParams params,
  ) async {
    return await repository.recordStudentAttendance(
      eventId: params.eventId,
      studentIdNumber: params.studentIdNumber,
      qrData: params.qrData,
    );
  }
}

/// Parameters for recording student attendance
class RecordStudentAttendanceParams {
  final String eventId;
  final String studentIdNumber;
  final String qrData;

  RecordStudentAttendanceParams({
    required this.eventId,
    required this.studentIdNumber,
    required this.qrData,
  });
}
