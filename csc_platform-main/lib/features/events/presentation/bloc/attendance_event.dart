import 'package:equatable/equatable.dart';

/// Base event class for Attendance feature
abstract class AttendanceEvent extends Equatable {
  const AttendanceEvent();

  @override
  List<Object?> get props => [];
}

/// Check in using QR code
class CheckInWithQRRequested extends AttendanceEvent {
  final String eventId;
  final String qrData;

  const CheckInWithQRRequested({
    required this.eventId,
    required this.qrData,
  });

  @override
  List<Object?> get props => [eventId, qrData];
}

/// Check in manually
class ManualCheckInRequested extends AttendanceEvent {
  final String eventId;

  const ManualCheckInRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Check out from event
class CheckOutRequested extends AttendanceEvent {
  final String eventId;

  const CheckOutRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Officer records student attendance by scanning QR
class RecordStudentAttendanceRequested extends AttendanceEvent {
  final String eventId;
  final String studentIdNumber;
  final String qrData;

  const RecordStudentAttendanceRequested({
    required this.eventId,
    required this.studentIdNumber,
    required this.qrData,
  });

  @override
  List<Object?> get props => [eventId, studentIdNumber, qrData];
}

/// Fetch attendance status for an event
class AttendanceStatusRequested extends AttendanceEvent {
  final String eventId;

  const AttendanceStatusRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Fetch attendance history
class AttendanceHistoryRequested extends AttendanceEvent {
  const AttendanceHistoryRequested();
}

/// Load more attendance history
class AttendanceHistoryLoadMore extends AttendanceEvent {
  const AttendanceHistoryLoadMore();
}

/// Sync offline attendance records
class SyncOfflineAttendanceRequested extends AttendanceEvent {
  const SyncOfflineAttendanceRequested();
}
