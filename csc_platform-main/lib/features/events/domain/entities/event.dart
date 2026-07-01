import 'package:equatable/equatable.dart';
import 'event_session.dart';

/// Event entity representing a campus event
class Event extends Equatable {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final DateTime startDateTime;
  final DateTime endDateTime;
  final String location;
  final String? locationDetails;
  final EventStatus status;
  final int maxAttendees;
  final int currentAttendees;
  final String organizerId;
  final String organizerName;
  final bool requiresRegistration;
  final bool requiresAttendance;
  final List<String> tags;
  final DateTime createdAt;
  final DateTime updatedAt;
  
  // Multi-session support
  final bool hasMultipleSessions;
  final List<EventSession> sessions;
  
  // Late check-in settings (used when hasMultipleSessions is false)
  final LateCheckInPolicy lateCheckInPolicy;
  final Duration? lateCheckInWindow;

  const Event({
    required this.id,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.startDateTime,
    required this.endDateTime,
    required this.location,
    this.locationDetails,
    required this.status,
    this.maxAttendees = 0,
    this.currentAttendees = 0,
    required this.organizerId,
    required this.organizerName,
    this.requiresRegistration = false,
    this.requiresAttendance = false,
    this.tags = const [],
    required this.createdAt,
    required this.updatedAt,
    this.hasMultipleSessions = false,
    this.sessions = const [],
    this.lateCheckInPolicy = LateCheckInPolicy.markAsLate,
    this.lateCheckInWindow,
  });

  bool get isUpcoming => status == EventStatus.published && startDateTime.isAfter(DateTime.now());
  bool get isOngoing => status == EventStatus.published && 
      DateTime.now().isAfter(startDateTime) &&
      DateTime.now().isBefore(endDateTime);
  bool get isPast => status == EventStatus.completed;
  bool get isScheduled => status == EventStatus.published;
  bool get isCancelled => status == EventStatus.cancelled;
  bool get isFull => maxAttendees > 0 && currentAttendees >= maxAttendees;
  bool get hasAvailableSpots => maxAttendees == 0 || currentAttendees < maxAttendees;
  
  /// Get the currently active session (if multi-session event)
  EventSession? get currentSession {
    if (!hasMultipleSessions || sessions.isEmpty) return null;
    return sessions.where((s) => s.isOngoing).firstOrNull;
  }
  
  /// Get the next upcoming session (if multi-session event)
  EventSession? get nextSession {
    if (!hasMultipleSessions || sessions.isEmpty) return null;
    final upcoming = sessions.where((s) => s.isUpcoming).toList()
      ..sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return upcoming.firstOrNull;
  }
  
  /// Get check-in availability for the event (or current session)
  CheckInAvailability getCheckInAvailability() {
    if (hasMultipleSessions && sessions.isNotEmpty) {
      final session = currentSession;
      if (session != null) {
        return session.getCheckInAvailability();
      }
      // No active session
      final next = nextSession;
      if (next != null) {
        return CheckInAvailability.notYetOpen;
      }
      return CheckInAvailability.closed;
    }
    
    // Single session event
    final now = DateTime.now();
    
    if (now.isBefore(startDateTime)) {
      return CheckInAvailability.notYetOpen;
    }
    
    if (now.isAfter(endDateTime)) {
      return CheckInAvailability.closed;
    }
    
    final lateWindow = lateCheckInWindow ?? const Duration(minutes: 15);
    final lateThreshold = startDateTime.add(lateWindow);
    
    if (now.isBefore(lateThreshold)) {
      return CheckInAvailability.onTime;
    }
    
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
        title,
        description,
        imageUrl,
        startDateTime,
        endDateTime,
        location,
        locationDetails,
        status,
        maxAttendees,
        currentAttendees,
        organizerId,
        organizerName,
        requiresRegistration,
        requiresAttendance,
        tags,
        createdAt,
        updatedAt,
        hasMultipleSessions,
        sessions,
        lateCheckInPolicy,
        lateCheckInWindow,
      ];
}

/// Event status enum
enum EventStatus {
  draft,
  published,
  ongoing,
  cancelled,
  completed;

  static EventStatus fromString(String value) {
    return EventStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => EventStatus.draft,
    );
  }
}
