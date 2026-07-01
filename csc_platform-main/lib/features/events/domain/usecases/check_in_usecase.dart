import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/attendance.dart';
import '../repositories/event_repository.dart';

/// Parameters for checking in with QR code
class CheckInWithQRParams {
  final String eventId;
  final String qrData;

  const CheckInWithQRParams({
    required this.eventId,
    required this.qrData,
  });
}

/// Use case for checking in with QR code
class CheckInWithQRUseCase {
  final AttendanceRepository repository;

  CheckInWithQRUseCase(this.repository);

  Future<Either<Failure, Attendance>> call(CheckInWithQRParams params) {
    return repository.checkInWithQR(
      eventId: params.eventId,
      qrData: params.qrData,
    );
  }
}
