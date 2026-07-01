import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/event_session.dart';

/// EventSession model for Firestore serialization/deserialization
class EventSessionModel extends EventSession {
  const EventSessionModel({
    required super.id,
    required super.eventId,
    required super.name,
    super.description,
    required super.startDateTime,
    required super.endDateTime,
    super.location,
    super.sessionOrder,
    super.requiresAttendance,
    super.lateCheckInPolicy,
    super.lateCheckInWindow,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create from Firestore document
  factory EventSessionModel.fromFirestore(DocumentSnapshot doc, String eventId) {
    final data = doc.data() as Map<String, dynamic>;
    return EventSessionModel(
      id: doc.id,
      eventId: eventId,
      name: data['name'] as String? ?? 'Session',
      description: data['description'] as String?,
      startDateTime: data['startDateTime'] != null
          ? (data['startDateTime'] as Timestamp).toDate()
          : DateTime.now(),
      endDateTime: data['endDateTime'] != null
          ? (data['endDateTime'] as Timestamp).toDate()
          : DateTime.now().add(const Duration(hours: 1)),
      location: data['location'] as String?,
      sessionOrder: data['sessionOrder'] as int? ?? 0,
      requiresAttendance: data['requiresAttendance'] as bool? ?? true,
      lateCheckInPolicy: LateCheckInPolicy.fromString(
        data['lateCheckInPolicy'] as String? ?? 'mark_as_late',
      ),
      lateCheckInWindow: data['lateCheckInWindowMinutes'] != null
          ? Duration(minutes: data['lateCheckInWindowMinutes'] as int)
          : const Duration(minutes: 15),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Create from Map
  factory EventSessionModel.fromMap(Map<String, dynamic> map, String eventId) {
    return EventSessionModel(
      id: map['id'] as String? ?? '',
      eventId: eventId,
      name: map['name'] as String? ?? 'Session',
      description: map['description'] as String?,
      startDateTime: map['startDateTime'] is Timestamp
          ? (map['startDateTime'] as Timestamp).toDate()
          : map['startDateTime'] is String
              ? DateTime.parse(map['startDateTime'] as String)
              : DateTime.now(),
      endDateTime: map['endDateTime'] is Timestamp
          ? (map['endDateTime'] as Timestamp).toDate()
          : map['endDateTime'] is String
              ? DateTime.parse(map['endDateTime'] as String)
              : DateTime.now().add(const Duration(hours: 1)),
      location: map['location'] as String?,
      sessionOrder: map['sessionOrder'] as int? ?? 0,
      requiresAttendance: map['requiresAttendance'] as bool? ?? true,
      lateCheckInPolicy: LateCheckInPolicy.fromString(
        map['lateCheckInPolicy'] as String? ?? 'mark_as_late',
      ),
      lateCheckInWindow: map['lateCheckInWindowMinutes'] != null
          ? Duration(minutes: map['lateCheckInWindowMinutes'] as int)
          : const Duration(minutes: 15),
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Convert to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'description': description,
      'startDateTime': Timestamp.fromDate(startDateTime),
      'endDateTime': Timestamp.fromDate(endDateTime),
      'location': location,
      'sessionOrder': sessionOrder,
      'requiresAttendance': requiresAttendance,
      'lateCheckInPolicy': lateCheckInPolicy.toApiString(),
      'lateCheckInWindowMinutes': lateCheckInWindow?.inMinutes ?? 15,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'eventId': eventId,
      'name': name,
      'description': description,
      'startDateTime': startDateTime.toIso8601String(),
      'endDateTime': endDateTime.toIso8601String(),
      'location': location,
      'sessionOrder': sessionOrder,
      'requiresAttendance': requiresAttendance,
      'lateCheckInPolicy': lateCheckInPolicy.toApiString(),
      'lateCheckInWindowMinutes': lateCheckInWindow?.inMinutes ?? 15,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory EventSessionModel.fromEntity(EventSession session) {
    return EventSessionModel(
      id: session.id,
      eventId: session.eventId,
      name: session.name,
      description: session.description,
      startDateTime: session.startDateTime,
      endDateTime: session.endDateTime,
      location: session.location,
      sessionOrder: session.sessionOrder,
      requiresAttendance: session.requiresAttendance,
      lateCheckInPolicy: session.lateCheckInPolicy,
      lateCheckInWindow: session.lateCheckInWindow,
      createdAt: session.createdAt,
      updatedAt: session.updatedAt,
    );
  }
}
