import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/event.dart';
import '../../domain/entities/event_session.dart';
import 'event_session_model.dart';

/// Event model for Firestore serialization/deserialization
class EventModel extends Event {
  final String? category;
  final bool isMandatory;
  final List<String> targetAudience;

  const EventModel({
    required super.id,
    required super.title,
    required super.description,
    super.imageUrl,
    required super.startDateTime,
    required super.endDateTime,
    required super.location,
    super.locationDetails,
    required super.status,
    super.maxAttendees,
    super.currentAttendees,
    required super.organizerId,
    required super.organizerName,
    super.requiresRegistration,
    super.requiresAttendance,
    super.tags,
    required super.createdAt,
    required super.updatedAt,
    super.hasMultipleSessions,
    super.sessions,
    super.lateCheckInPolicy,
    super.lateCheckInWindow,
    this.category,
    this.isMandatory = false,
    this.targetAudience = const ['all'],
  });

  /// Create from Firestore document
  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    // Parse sessions if available
    List<EventSession> sessions = [];
    if (data['sessions'] != null && data['sessions'] is List) {
      sessions = (data['sessions'] as List)
          .map((s) => EventSessionModel.fromMap(s as Map<String, dynamic>, doc.id))
          .toList();
      // Sort by session order
      sessions.sort((a, b) => a.sessionOrder.compareTo(b.sessionOrder));
    }
    
    return EventModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      imageUrl: data['imageUrl'] as String?,
      startDateTime: data['startDateTime'] != null
          ? (data['startDateTime'] as Timestamp).toDate()
          : DateTime.now(),
      endDateTime: data['endDateTime'] != null
          ? (data['endDateTime'] as Timestamp).toDate()
          : DateTime.now(),
      location: data['location'] as String? ?? '',
      locationDetails: data['locationDetails'] as String?,
      status: _mapFirestoreStatus(data['status'] as String? ?? 'draft'),
      maxAttendees: data['maxAttendees'] as int? ?? 0,
      currentAttendees: data['currentAttendees'] as int? ?? 0,
      organizerId: data['createdBy'] as String? ?? '',
      organizerName: data['organizer'] as String? ?? 'CSC',
      requiresRegistration: data['requiresRegistration'] as bool? ?? false,
      requiresAttendance: data['isMandatory'] as bool? ?? false,
      tags: (data['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      hasMultipleSessions: data['hasMultipleSessions'] as bool? ?? sessions.isNotEmpty,
      sessions: sessions,
      lateCheckInPolicy: LateCheckInPolicy.fromString(
        data['lateCheckInPolicy'] as String? ?? 'mark_as_late',
      ),
      lateCheckInWindow: data['lateCheckInWindowMinutes'] != null
          ? Duration(minutes: data['lateCheckInWindowMinutes'] as int)
          : const Duration(minutes: 15),
      category: data['category'] as String?,
      isMandatory: data['isMandatory'] as bool? ?? false,
      targetAudience: (data['targetAudience'] as List<dynamic>?)?.cast<String>() ?? ['all'],
    );
  }

  /// Map Firestore status to EventStatus enum
  static EventStatus _mapFirestoreStatus(String status) {
    switch (status.toLowerCase()) {
      case 'upcoming':
      case 'scheduled':
      case 'published':
        return EventStatus.published;
      case 'ongoing':
        return EventStatus.ongoing;
      case 'completed':
      case 'past':
        return EventStatus.completed;
      case 'cancelled':
        return EventStatus.cancelled;
      case 'draft':
      default:
        return EventStatus.draft;
    }
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    // Parse sessions if available
    List<EventSession> sessions = [];
    if (json['sessions'] != null && json['sessions'] is List) {
      sessions = (json['sessions'] as List)
          .map((s) => EventSessionModel.fromMap(s as Map<String, dynamic>, json['id'] as String))
          .toList();
      sessions.sort((a, b) => a.sessionOrder.compareTo(b.sessionOrder));
    }
    
    return EventModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      imageUrl: json['image_url'] as String? ?? json['imageUrl'] as String?,
      startDateTime: json['startDateTime'] is Timestamp
          ? (json['startDateTime'] as Timestamp).toDate()
          : DateTime.parse(json['start_date_time'] as String),
      endDateTime: json['endDateTime'] is Timestamp
          ? (json['endDateTime'] as Timestamp).toDate()
          : DateTime.parse(json['end_date_time'] as String),
      location: json['location'] as String,
      locationDetails: json['location_details'] as String? ?? json['locationDetails'] as String?,
      status: EventStatus.fromString(json['status'] as String? ?? 'draft'),
      maxAttendees: json['max_attendees'] as int? ?? json['maxAttendees'] as int? ?? 0,
      currentAttendees: json['current_attendees'] as int? ?? json['currentAttendees'] as int? ?? 0,
      organizerId: json['organizer_id'] as String? ?? json['createdBy'] as String? ?? '',
      organizerName: json['organizer_name'] as String? ?? json['organizer'] as String? ?? 'CSC',
      requiresRegistration: json['requires_registration'] as bool? ?? false,
      requiresAttendance: json['requires_attendance'] as bool? ?? json['isMandatory'] as bool? ?? false,
      tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? [],
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : DateTime.parse(json['updated_at'] as String),
      hasMultipleSessions: json['hasMultipleSessions'] as bool? ?? sessions.isNotEmpty,
      sessions: sessions,
      lateCheckInPolicy: LateCheckInPolicy.fromString(
        json['lateCheckInPolicy'] as String? ?? 'mark_as_late',
      ),
      lateCheckInWindow: json['lateCheckInWindowMinutes'] != null
          ? Duration(minutes: json['lateCheckInWindowMinutes'] as int)
          : const Duration(minutes: 15),
      category: json['category'] as String?,
      isMandatory: json['isMandatory'] as bool? ?? false,
      targetAudience: (json['targetAudience'] as List<dynamic>?)?.cast<String>() ?? ['all'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'start_date_time': startDateTime.toIso8601String(),
      'end_date_time': endDateTime.toIso8601String(),
      'location': location,
      'location_details': locationDetails,
      'status': status.name,
      'max_attendees': maxAttendees,
      'current_attendees': currentAttendees,
      'organizer_id': organizerId,
      'organizer_name': organizerName,
      'requires_registration': requiresRegistration,
      'requires_attendance': requiresAttendance,
      'tags': tags,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
      'hasMultipleSessions': hasMultipleSessions,
      'sessions': sessions.map((s) => EventSessionModel.fromEntity(s).toJson()).toList(),
      'lateCheckInPolicy': lateCheckInPolicy.toApiString(),
      'lateCheckInWindowMinutes': lateCheckInWindow?.inMinutes ?? 15,
      'category': category,
      'isMandatory': isMandatory,
      'targetAudience': targetAudience,
    };
  }

  factory EventModel.fromEntity(Event event) {
    return EventModel(
      id: event.id,
      title: event.title,
      description: event.description,
      imageUrl: event.imageUrl,
      startDateTime: event.startDateTime,
      endDateTime: event.endDateTime,
      location: event.location,
      locationDetails: event.locationDetails,
      status: event.status,
      maxAttendees: event.maxAttendees,
      currentAttendees: event.currentAttendees,
      organizerId: event.organizerId,
      organizerName: event.organizerName,
      requiresRegistration: event.requiresRegistration,
      requiresAttendance: event.requiresAttendance,
      tags: event.tags,
      createdAt: event.createdAt,
      updatedAt: event.updatedAt,
      hasMultipleSessions: event.hasMultipleSessions,
      sessions: event.sessions,
      lateCheckInPolicy: event.lateCheckInPolicy,
      lateCheckInWindow: event.lateCheckInWindow,
    );
  }
}
