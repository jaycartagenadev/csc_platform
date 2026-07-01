import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/event.dart';
import '../entities/attendance.dart';
import '../entities/event_registration.dart';

/// Repository interface for events
abstract class EventRepository {
  /// Get list of events with pagination and filters
  Future<Either<Failure, List<Event>>> getEvents({
    required int page,
    required int limit,
    String? searchQuery,
    EventStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  });

  /// Get event detail by id
  Future<Either<Failure, Event>> getEventById(String id);

  /// Get user's registered events
  Future<Either<Failure, List<Event>>> getMyEvents({
    required int page,
    required int limit,
  });

  /// Register for an event
  Future<Either<Failure, EventRegistration>> registerForEvent(String eventId);

  /// Cancel event registration
  Future<Either<Failure, void>> cancelRegistration(String eventId);

  /// Get registration status for an event
  Future<Either<Failure, EventRegistration?>> getRegistrationStatus(String eventId);
}

/// Repository interface for attendance
abstract class AttendanceRepository {
  /// Check in to an event using QR code
  Future<Either<Failure, Attendance>> checkInWithQR({
    required String eventId,
    required String qrData,
  });

  /// Check in to an event manually
  Future<Either<Failure, Attendance>> checkInManually({
    required String eventId,
  });

  /// Check out from an event
  Future<Either<Failure, Attendance>> checkOut(String eventId);

  /// Get attendance record for an event
  Future<Either<Failure, Attendance?>> getMyAttendance(String eventId);

  /// Get all attendance records for the user
  Future<Either<Failure, List<Attendance>>> getMyAttendanceHistory({
    required int page,
    required int limit,
  });

  /// Sync offline attendance records
  Future<Either<Failure, List<Attendance>>> syncOfflineAttendance(
    List<Map<String, dynamic>> offlineRecords,
  );

  /// Record student attendance (officer action)
  Future<Either<Failure, Attendance>> recordStudentAttendance({
    required String eventId,
    required String studentIdNumber,
    required String qrData,
  });
}
