import 'package:equatable/equatable.dart';

/// Attendance entity representing a user's attendance record
class Attendance extends Equatable {
  final String id;
  final String eventId;
  final String? sessionId; // For multi-session events
  final String userId;
  final String userName;
  final AttendanceStatus status;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? checkInMethod;
  final String? notes;
  final bool isLate;
  final LateCheckInStatus? lateStatus;
  final String? approvedBy; // Officer who approved late check-in
  final DateTime? approvalTime;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Attendance({
    required this.id,
    required this.eventId,
    this.sessionId,
    required this.userId,
    required this.userName,
    required this.status,
    this.checkInTime,
    this.checkOutTime,
    this.checkInMethod,
    this.notes,
    this.isLate = false,
    this.lateStatus,
    this.approvedBy,
    this.approvalTime,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCheckedIn => status == AttendanceStatus.checkedIn;
  bool get isCheckedOut => status == AttendanceStatus.checkedOut;
  bool get isPendingApproval => lateStatus == LateCheckInStatus.pendingApproval;
  bool get isApproved => lateStatus == LateCheckInStatus.approved;
  bool get isDenied => lateStatus == LateCheckInStatus.denied;

  /// Create a copy with updated fields
  Attendance copyWith({
    String? id,
    String? eventId,
    String? sessionId,
    String? userId,
    String? userName,
    AttendanceStatus? status,
    DateTime? checkInTime,
    DateTime? checkOutTime,
    String? checkInMethod,
    String? notes,
    bool? isLate,
    LateCheckInStatus? lateStatus,
    String? approvedBy,
    DateTime? approvalTime,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Attendance(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      sessionId: sessionId ?? this.sessionId,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      status: status ?? this.status,
      checkInTime: checkInTime ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      checkInMethod: checkInMethod ?? this.checkInMethod,
      notes: notes ?? this.notes,
      isLate: isLate ?? this.isLate,
      lateStatus: lateStatus ?? this.lateStatus,
      approvedBy: approvedBy ?? this.approvedBy,
      approvalTime: approvalTime ?? this.approvalTime,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        eventId,
        sessionId,
        userId,
        userName,
        status,
        checkInTime,
        checkOutTime,
        checkInMethod,
        notes,
        isLate,
        lateStatus,
        approvedBy,
        approvalTime,
        createdAt,
        updatedAt,
      ];
}

/// Late check-in approval status
enum LateCheckInStatus {
  /// Automatically marked as late (no approval needed)
  autoMarked,
  
  /// Pending approval from officer/admin
  pendingApproval,
  
  /// Approved by officer/admin
  approved,
  
  /// Denied by officer/admin
  denied;

  static LateCheckInStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'auto_marked':
      case 'automarked':
        return LateCheckInStatus.autoMarked;
      case 'pending_approval':
      case 'pendingapproval':
      case 'pending':
        return LateCheckInStatus.pendingApproval;
      case 'approved':
        return LateCheckInStatus.approved;
      case 'denied':
      case 'rejected':
        return LateCheckInStatus.denied;
      default:
        return LateCheckInStatus.autoMarked;
    }
  }

  String toApiString() {
    switch (this) {
      case LateCheckInStatus.autoMarked:
        return 'auto_marked';
      case LateCheckInStatus.pendingApproval:
        return 'pending_approval';
      case LateCheckInStatus.approved:
        return 'approved';
      case LateCheckInStatus.denied:
        return 'denied';
    }
  }
  
  String get displayName {
    switch (this) {
      case LateCheckInStatus.autoMarked:
        return 'Late';
      case LateCheckInStatus.pendingApproval:
        return 'Pending Approval';
      case LateCheckInStatus.approved:
        return 'Approved';
      case LateCheckInStatus.denied:
        return 'Denied';
    }
  }
}

/// Attendance status enum
enum AttendanceStatus {
  registered,
  checkedIn,
  checkedOut,
  absent,
  excused;

  static AttendanceStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'registered':
        return AttendanceStatus.registered;
      case 'checked_in':
      case 'checkedin':
        return AttendanceStatus.checkedIn;
      case 'checked_out':
      case 'checkedout':
        return AttendanceStatus.checkedOut;
      case 'absent':
        return AttendanceStatus.absent;
      case 'excused':
        return AttendanceStatus.excused;
      default:
        return AttendanceStatus.registered;
    }
  }

  String toApiString() {
    switch (this) {
      case AttendanceStatus.registered:
        return 'registered';
      case AttendanceStatus.checkedIn:
        return 'checked_in';
      case AttendanceStatus.checkedOut:
        return 'checked_out';
      case AttendanceStatus.absent:
        return 'absent';
      case AttendanceStatus.excused:
        return 'excused';
    }
  }
}

/// Check-in method enum
enum CheckInMethod {
  qrCode,
  manual,
  nfc,
  geolocation;

  static CheckInMethod fromString(String value) {
    switch (value.toLowerCase()) {
      case 'qr_code':
      case 'qrcode':
        return CheckInMethod.qrCode;
      case 'manual':
        return CheckInMethod.manual;
      case 'nfc':
        return CheckInMethod.nfc;
      case 'geolocation':
        return CheckInMethod.geolocation;
      default:
        return CheckInMethod.manual;
    }
  }

  String toApiString() {
    switch (this) {
      case CheckInMethod.qrCode:
        return 'qr_code';
      case CheckInMethod.manual:
        return 'manual';
      case CheckInMethod.nfc:
        return 'nfc';
      case CheckInMethod.geolocation:
        return 'geolocation';
    }
  }
}
