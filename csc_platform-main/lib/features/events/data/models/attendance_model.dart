import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/attendance.dart';

/// Attendance model for Firestore serialization/deserialization
class AttendanceModel extends Attendance {
  final String? idNumber;
  final String? userEmail;
  final String? department;

  const AttendanceModel({
    required super.id,
    required super.eventId,
    super.sessionId,
    required super.userId,
    required super.userName,
    required super.status,
    super.checkInTime,
    super.checkOutTime,
    super.checkInMethod,
    super.notes,
    super.isLate,
    super.lateStatus,
    super.approvedBy,
    super.approvalTime,
    required super.createdAt,
    required super.updatedAt,
    this.idNumber,
    this.userEmail,
    this.department,
  });

  /// Create an AttendanceModel from a Firestore document snapshot
  factory AttendanceModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return AttendanceModel(
      id: doc.id,
      eventId: data['eventId'] as String? ?? '',
      sessionId: data['sessionId'] as String?,
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? 'Unknown',
      status: _mapFirestoreStatus(data['status'] as String?),
      checkInTime: data['checkedInAt'] != null
          ? (data['checkedInAt'] as Timestamp).toDate()
          : null,
      checkOutTime: data['checkedOutAt'] != null
          ? (data['checkedOutAt'] as Timestamp).toDate()
          : null,
      checkInMethod: data['checkInMethod'] as String?,
      notes: data['notes'] as String?,
      isLate: data['isLate'] as bool? ?? false,
      lateStatus: data['lateStatus'] != null
          ? LateCheckInStatus.fromString(data['lateStatus'] as String)
          : null,
      approvedBy: data['approvedBy'] as String?,
      approvalTime: data['approvalTime'] != null
          ? (data['approvalTime'] as Timestamp).toDate()
          : null,
      createdAt: data['checkedInAt'] != null
          ? (data['checkedInAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      idNumber: data['idNumber'] as String?,
      userEmail: data['userEmail'] as String?,
      department: data['department'] as String?,
    );
  }

  /// Map Firestore status string to AttendanceStatus
  static AttendanceStatus _mapFirestoreStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'checked_in':
      case 'checkedin':
      case 'present':
        return AttendanceStatus.checkedIn;
      case 'checked_out':
      case 'checkedout':
        return AttendanceStatus.checkedOut;
      case 'absent':
        return AttendanceStatus.absent;
      case 'registered':
      default:
        return AttendanceStatus.registered;
    }
  }

  /// Convert to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      'eventId': eventId,
      'sessionId': sessionId,
      'userId': userId,
      'userName': userName,
      'status': status.toApiString(),
      'checkedInAt': checkInTime != null 
          ? Timestamp.fromDate(checkInTime!) 
          : FieldValue.serverTimestamp(),
      'checkedOutAt': checkOutTime != null 
          ? Timestamp.fromDate(checkOutTime!) 
          : null,
      'checkInMethod': checkInMethod,
      'notes': notes,
      'isLate': isLate,
      'lateStatus': lateStatus?.toApiString(),
      'approvedBy': approvedBy,
      'approvalTime': approvalTime != null
          ? Timestamp.fromDate(approvalTime!)
          : null,
    };
  }

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id: json['id'] as String,
      eventId: json['event_id'] as String? ?? json['eventId'] as String? ?? '',
      sessionId: json['session_id'] as String? ?? json['sessionId'] as String?,
      userId: json['user_id'] as String? ?? json['userId'] as String? ?? '',
      userName: json['user_name'] as String? ?? json['userName'] as String? ?? '',
      status: AttendanceStatus.fromString(json['status'] as String? ?? 'registered'),
      checkInTime: json['check_in_time'] != null
          ? DateTime.parse(json['check_in_time'] as String)
          : json['checkedInAt'] != null
              ? (json['checkedInAt'] as Timestamp).toDate()
              : null,
      checkOutTime: json['check_out_time'] != null
          ? DateTime.parse(json['check_out_time'] as String)
          : json['checkedOutAt'] != null
              ? (json['checkedOutAt'] as Timestamp).toDate()
              : null,
      checkInMethod: json['check_in_method'] as String? ?? json['checkInMethod'] as String?,
      notes: json['notes'] as String?,
      isLate: json['is_late'] as bool? ?? json['isLate'] as bool? ?? false,
      lateStatus: json['late_status'] != null
          ? LateCheckInStatus.fromString(json['late_status'] as String)
          : json['lateStatus'] != null
              ? LateCheckInStatus.fromString(json['lateStatus'] as String)
              : null,
      approvedBy: json['approved_by'] as String? ?? json['approvedBy'] as String?,
      approvalTime: json['approval_time'] != null
          ? DateTime.parse(json['approval_time'] as String)
          : json['approvalTime'] != null
              ? (json['approvalTime'] as Timestamp).toDate()
              : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : DateTime.now(),
      idNumber: json['id_number'] as String? ?? json['idNumber'] as String?,
      userEmail: json['user_email'] as String? ?? json['userEmail'] as String?,
      department: json['department'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId,
      'session_id': sessionId,
      'user_id': userId,
      'user_name': userName,
      'status': status.toApiString(),
      'check_in_time': checkInTime?.toIso8601String(),
      'check_out_time': checkOutTime?.toIso8601String(),
      'check_in_method': checkInMethod,
      'notes': notes,
      'is_late': isLate,
      'late_status': lateStatus?.toApiString(),
      'approved_by': approvedBy,
      'approval_time': approvalTime?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'id_number': idNumber,
      'user_email': userEmail,
      'department': department,
    };
  }

  factory AttendanceModel.fromEntity(Attendance attendance) {
    return AttendanceModel(
      id: attendance.id,
      eventId: attendance.eventId,
      sessionId: attendance.sessionId,
      userId: attendance.userId,
      userName: attendance.userName,
      status: attendance.status,
      checkInTime: attendance.checkInTime,
      checkOutTime: attendance.checkOutTime,
      checkInMethod: attendance.checkInMethod,
      notes: attendance.notes,
      isLate: attendance.isLate,
      lateStatus: attendance.lateStatus,
      approvedBy: attendance.approvedBy,
      approvalTime: attendance.approvalTime,
      createdAt: attendance.createdAt,
      updatedAt: attendance.updatedAt,
    );
  }
}
