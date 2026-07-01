import 'package:equatable/equatable.dart';

/// Represents a single session within an event (for multi-day or multi-session events)
class EventSession extends Equatable {
  final String id;
  final String eventId;
  final String name;
  final String? description;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String? location;
  final int sessionOrder;
  final bool requiresAttendance;
  final LateCheckInPolicy lateCheckInPolicy;
  final Duration? lateCheckInWindow;
  final DateTime createdAt;
  final DateTime updatedAt;

  const EventSession({
    required this.id,
    required this.eventId,
    required this.name,
    this.description,
    required this.startDateTime,
    required this.endDateTime,
    this.location,
    this.sessionOrder = 0,
    this.requiresAttendance = true,
    this.lateCheckInPolicy = LateCheckInPolicy.markAsLate,
    this.lateCheckInWindow,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Whether the session is currently active
  bool get isOngoing {
    final now = DateTime.now();
    return now.isAfter(startDateTime) && now.isBefore(endDateTime);
  }

  /// Whether the session has ended
  bool get hasEnded => DateTime.now().isAfter(endDateTime);

  /// Whether the session hasn't started yet
  bool get isUpcoming => DateTime.now().isBefore(startDateTime);

  /// Whether check-in is currently allowed based on policy
  CheckInAvailability getCheckInAvailability() {
    final now = DateTime.now();
    
    // Before session starts
    if (now.isBefore(startDateTime)) {
      return CheckInAvailability.notYetOpen;
    }
    
    // Session has completely ended
    if (now.isAfter(endDateTime)) {
      return CheckInAvailability.closed;
    }
    
    // Within late window or on-time
    final lateWindow = lateCheckInWindow ?? const Duration(minutes: 15);
    final lateThreshold = startDateTime.add(lateWindow);
    
    if (now.isBefore(lateThreshold)) {
      return CheckInAvailability.onTime;
    }
    
    // After late threshold but still during session
    switch (lateCheckInPolicy) {
      case LateCheckInPolicy.markAsLate:
        return CheckInAvailability.late;
      case LateCheckInPolicy.notAllowed:
        return CheckInAvailability.closed;
      case LateCheckInPolicy.requiresApproval:
        return CheckInAvailability.requiresApproval;
      case LateCheckInPolicy.allowed:
        return CheckInAvailability.onTime;
    }
  }

  @override
  List<Object?> get props => [
        id,
        eventId,
        name,
        description,
        startDateTime,
        endDateTime,
        location,
        sessionOrder,
        requiresAttendance,
        lateCheckInPolicy,
        lateCheckInWindow,
        createdAt,
        updatedAt,
      ];
}

/// Policy for handling late check-ins
enum LateCheckInPolicy {
  /// Allow check-in but mark attendance as late
  markAsLate,
  
  /// Do not allow late check-ins
  notAllowed,
  
  /// Require officer/admin approval for late check-ins
  requiresApproval,
  
  /// Allow late check-ins without penalty
  allowed;

  static LateCheckInPolicy fromString(String value) {
    switch (value.toLowerCase()) {
      case 'mark_as_late':
      case 'markaslate':
        return LateCheckInPolicy.markAsLate;
      case 'not_allowed':
      case 'notallowed':
        return LateCheckInPolicy.notAllowed;
      case 'requires_approval':
      case 'requiresapproval':
        return LateCheckInPolicy.requiresApproval;
      case 'allowed':
        return LateCheckInPolicy.allowed;
      default:
        return LateCheckInPolicy.markAsLate;
    }
  }

  String toApiString() {
    switch (this) {
      case LateCheckInPolicy.markAsLate:
        return 'mark_as_late';
      case LateCheckInPolicy.notAllowed:
        return 'not_allowed';
      case LateCheckInPolicy.requiresApproval:
        return 'requires_approval';
      case LateCheckInPolicy.allowed:
        return 'allowed';
    }
  }
  
  String get displayName {
    switch (this) {
      case LateCheckInPolicy.markAsLate:
        return 'Mark as Late';
      case LateCheckInPolicy.notAllowed:
        return 'Not Allowed';
      case LateCheckInPolicy.requiresApproval:
        return 'Requires Approval';
      case LateCheckInPolicy.allowed:
        return 'Allowed';
    }
  }
}

/// Check-in availability status
enum CheckInAvailability {
  /// Check-in not yet open (before session start)
  notYetOpen,
  
  /// On-time check-in available
  onTime,
  
  /// Late check-in (past the allowed window)
  late,
  
  /// Requires approval for check-in
  requiresApproval,
  
  /// Check-in is closed
  closed;
  
  String get displayMessage {
    switch (this) {
      case CheckInAvailability.notYetOpen:
        return 'Check-in not yet available';
      case CheckInAvailability.onTime:
        return 'Check-in available';
      case CheckInAvailability.late:
        return 'Late check-in';
      case CheckInAvailability.requiresApproval:
        return 'Requires approval';
      case CheckInAvailability.closed:
        return 'Check-in closed';
    }
  }
}
