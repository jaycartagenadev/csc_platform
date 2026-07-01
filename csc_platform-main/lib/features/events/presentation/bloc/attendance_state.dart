import 'package:equatable/equatable.dart';
import '../../domain/entities/attendance.dart';

/// Base state class for Attendance feature
abstract class AttendanceState extends Equatable {
  const AttendanceState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class AttendanceInitial extends AttendanceState {
  const AttendanceInitial();
}

/// Checking in
class AttendanceCheckingIn extends AttendanceState {
  const AttendanceCheckingIn();
}

/// Check-in successful
class AttendanceCheckInSuccess extends AttendanceState {
  final Attendance attendance;
  final bool isOffline;

  const AttendanceCheckInSuccess({
    required this.attendance,
    this.isOffline = false,
  });

  @override
  List<Object?> get props => [attendance, isOffline];
}

/// Check-in queued for offline sync
class AttendanceCheckInQueued extends AttendanceState {
  final String eventId;
  final String message;

  const AttendanceCheckInQueued({
    required this.eventId,
    required this.message,
  });

  @override
  List<Object?> get props => [eventId, message];
}

/// Check-in failed
class AttendanceCheckInError extends AttendanceState {
  final String message;

  const AttendanceCheckInError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Checking out
class AttendanceCheckingOut extends AttendanceState {
  const AttendanceCheckingOut();
}

/// Check-out successful
class AttendanceCheckOutSuccess extends AttendanceState {
  final Attendance attendance;

  const AttendanceCheckOutSuccess({required this.attendance});

  @override
  List<Object?> get props => [attendance];
}

/// Check-out failed
class AttendanceCheckOutError extends AttendanceState {
  final String message;

  const AttendanceCheckOutError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Loading attendance status
class AttendanceStatusLoading extends AttendanceState {
  const AttendanceStatusLoading();
}

/// Attendance status loaded
class AttendanceStatusLoaded extends AttendanceState {
  final Attendance? attendance;

  const AttendanceStatusLoaded({this.attendance});

  @override
  List<Object?> get props => [attendance];
}

/// Error loading attendance status
class AttendanceStatusError extends AttendanceState {
  final String message;

  const AttendanceStatusError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Loading attendance history
class AttendanceHistoryLoading extends AttendanceState {
  const AttendanceHistoryLoading();
}

/// Attendance history loaded
class AttendanceHistoryLoaded extends AttendanceState {
  final List<Attendance> records;
  final bool hasReachedMax;
  final int currentPage;

  const AttendanceHistoryLoaded({
    required this.records,
    this.hasReachedMax = false,
    this.currentPage = 1,
  });

  @override
  List<Object?> get props => [records, hasReachedMax, currentPage];

  AttendanceHistoryLoaded copyWith({
    List<Attendance>? records,
    bool? hasReachedMax,
    int? currentPage,
  }) {
    return AttendanceHistoryLoaded(
      records: records ?? this.records,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
    );
  }
}

/// Error loading attendance history
class AttendanceHistoryError extends AttendanceState {
  final String message;

  const AttendanceHistoryError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Syncing offline attendance
class AttendanceSyncing extends AttendanceState {
  const AttendanceSyncing();
}

/// Sync completed
class AttendanceSyncSuccess extends AttendanceState {
  final int syncedCount;

  const AttendanceSyncSuccess({required this.syncedCount});

  @override
  List<Object?> get props => [syncedCount];
}

/// Sync failed
class AttendanceSyncError extends AttendanceState {
  final String message;

  const AttendanceSyncError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Recording student attendance (officer action)
class AttendanceRecording extends AttendanceState {
  const AttendanceRecording();
}

/// Student attendance recorded successfully
class AttendanceRecorded extends AttendanceState {
  final Attendance attendance;
  final String? studentIdNumber;

  const AttendanceRecorded({
    required this.attendance,
    this.studentIdNumber,
  });

  @override
  List<Object?> get props => [attendance, studentIdNumber];
}

/// General error state
class AttendanceError extends AttendanceState {
  final String message;

  const AttendanceError({required this.message});

  @override
  List<Object?> get props => [message];
}
