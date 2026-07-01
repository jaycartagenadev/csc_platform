import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/check_in_usecase.dart';
import '../../domain/usecases/record_student_attendance_usecase.dart';
import '../../domain/repositories/event_repository.dart';
import '../../../events/data/datasources/attendance_local_datasource.dart';
import 'attendance_event.dart';
import 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  final CheckInWithQRUseCase checkInWithQRUseCase;
  final RecordStudentAttendanceUseCase recordStudentAttendanceUseCase;
  final AttendanceRepository attendanceRepository;
  final AttendanceLocalDataSource localDataSource;

  static const int _pageSize = 20;

  AttendanceBloc({
    required this.checkInWithQRUseCase,
    required this.recordStudentAttendanceUseCase,
    required this.attendanceRepository,
    required this.localDataSource,
  }) : super(const AttendanceInitial()) {
    on<CheckInWithQRRequested>(_onCheckInWithQR);
    on<ManualCheckInRequested>(_onManualCheckIn);
    on<CheckOutRequested>(_onCheckOut);
    on<AttendanceStatusRequested>(_onStatusRequested);
    on<AttendanceHistoryRequested>(_onHistoryRequested);
    on<AttendanceHistoryLoadMore>(_onHistoryLoadMore);
    on<SyncOfflineAttendanceRequested>(_onSyncOffline);
    on<RecordStudentAttendanceRequested>(_onRecordStudentAttendance);
  }

  Future<void> _onCheckInWithQR(
    CheckInWithQRRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceCheckingIn());

    final result = await checkInWithQRUseCase(CheckInWithQRParams(
      eventId: event.eventId,
      qrData: event.qrData,
    ));

    result.fold(
      (failure) {
        // Check if it's an offline queue message
        if (failure.message.contains('offline')) {
          emit(AttendanceCheckInQueued(
            eventId: event.eventId,
            message: failure.message,
          ));
        } else {
          emit(AttendanceCheckInError(message: failure.message));
        }
      },
      (attendance) => emit(AttendanceCheckInSuccess(attendance: attendance)),
    );
  }

  Future<void> _onManualCheckIn(
    ManualCheckInRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceCheckingIn());

    final result = await attendanceRepository.checkInManually(
      eventId: event.eventId,
    );

    result.fold(
      (failure) {
        if (failure.message.contains('offline')) {
          emit(AttendanceCheckInQueued(
            eventId: event.eventId,
            message: failure.message,
          ));
        } else {
          emit(AttendanceCheckInError(message: failure.message));
        }
      },
      (attendance) => emit(AttendanceCheckInSuccess(attendance: attendance)),
    );
  }

  Future<void> _onCheckOut(
    CheckOutRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceCheckingOut());

    final result = await attendanceRepository.checkOut(event.eventId);

    result.fold(
      (failure) => emit(AttendanceCheckOutError(message: failure.message)),
      (attendance) => emit(AttendanceCheckOutSuccess(attendance: attendance)),
    );
  }

  Future<void> _onStatusRequested(
    AttendanceStatusRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceStatusLoading());

    final result = await attendanceRepository.getMyAttendance(event.eventId);

    result.fold(
      (failure) => emit(AttendanceStatusError(message: failure.message)),
      (attendance) => emit(AttendanceStatusLoaded(attendance: attendance)),
    );
  }

  Future<void> _onHistoryRequested(
    AttendanceHistoryRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceHistoryLoading());

    final result = await attendanceRepository.getMyAttendanceHistory(
      page: 1,
      limit: _pageSize,
    );

    result.fold(
      (failure) => emit(AttendanceHistoryError(message: failure.message)),
      (records) => emit(AttendanceHistoryLoaded(
        records: records,
        hasReachedMax: records.length < _pageSize,
        currentPage: 1,
      )),
    );
  }

  Future<void> _onHistoryLoadMore(
    AttendanceHistoryLoadMore event,
    Emitter<AttendanceState> emit,
  ) async {
    final currentState = state;
    if (currentState is! AttendanceHistoryLoaded || currentState.hasReachedMax) {
      return;
    }

    final nextPage = currentState.currentPage + 1;
    final result = await attendanceRepository.getMyAttendanceHistory(
      page: nextPage,
      limit: _pageSize,
    );

    result.fold(
      (failure) => emit(AttendanceHistoryError(message: failure.message)),
      (records) => emit(currentState.copyWith(
        records: [...currentState.records, ...records],
        hasReachedMax: records.length < _pageSize,
        currentPage: nextPage,
      )),
    );
  }

  Future<void> _onSyncOffline(
    SyncOfflineAttendanceRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceSyncing());

    try {
      final pendingRecords = await localDataSource.getPendingOfflineCheckIns();
      
      if (pendingRecords.isEmpty) {
        emit(const AttendanceSyncSuccess(syncedCount: 0));
        return;
      }

      final result = await attendanceRepository.syncOfflineAttendance(pendingRecords);

      result.fold(
        (failure) => emit(AttendanceSyncError(message: failure.message)),
        (synced) => emit(AttendanceSyncSuccess(syncedCount: synced.length)),
      );
    } catch (e) {
      emit(AttendanceSyncError(message: e.toString()));
    }
  }

  Future<void> _onRecordStudentAttendance(
    RecordStudentAttendanceRequested event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceRecording());

    final result = await recordStudentAttendanceUseCase(RecordStudentAttendanceParams(
      eventId: event.eventId,
      studentIdNumber: event.studentIdNumber,
      qrData: event.qrData,
    ));

    result.fold(
      (failure) => emit(AttendanceError(message: failure.message)),
      (attendance) => emit(AttendanceRecorded(
        attendance: attendance,
        studentIdNumber: event.studentIdNumber,
      )),
    );
  }
}
