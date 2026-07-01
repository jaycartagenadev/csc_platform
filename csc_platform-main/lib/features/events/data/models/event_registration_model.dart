import '../../domain/entities/event_registration.dart';

/// Event registration model for API serialization/deserialization
class EventRegistrationModel extends EventRegistration {
  const EventRegistrationModel({
    required super.id,
    required super.eventId,
    required super.userId,
    required super.userName,
    required super.status,
    required super.registeredAt,
    super.cancelledAt,
    super.cancellationReason,
  });

  factory EventRegistrationModel.fromJson(Map<String, dynamic> json) {
    return EventRegistrationModel(
      id: json['id'] as String,
      eventId: json['event_id'] as String,
      userId: json['user_id'] as String,
      userName: json['user_name'] as String,
      status: RegistrationStatus.fromString(json['status'] as String? ?? 'pending'),
      registeredAt: DateTime.parse(json['registered_at'] as String),
      cancelledAt: json['cancelled_at'] != null
          ? DateTime.parse(json['cancelled_at'] as String)
          : null,
      cancellationReason: json['cancellation_reason'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'event_id': eventId,
      'user_id': userId,
      'user_name': userName,
      'status': status.name,
      'registered_at': registeredAt.toIso8601String(),
      'cancelled_at': cancelledAt?.toIso8601String(),
      'cancellation_reason': cancellationReason,
    };
  }

  factory EventRegistrationModel.fromEntity(EventRegistration registration) {
    return EventRegistrationModel(
      id: registration.id,
      eventId: registration.eventId,
      userId: registration.userId,
      userName: registration.userName,
      status: registration.status,
      registeredAt: registration.registeredAt,
      cancelledAt: registration.cancelledAt,
      cancellationReason: registration.cancellationReason,
    );
  }
}
