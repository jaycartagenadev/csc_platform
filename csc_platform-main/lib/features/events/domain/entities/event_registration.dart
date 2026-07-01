import 'package:equatable/equatable.dart';

/// Event registration entity representing a user's registration for an event
class EventRegistration extends Equatable {
  final String id;
  final String eventId;
  final String userId;
  final String userName;
  final RegistrationStatus status;
  final DateTime registeredAt;
  final DateTime? cancelledAt;
  final String? cancellationReason;

  const EventRegistration({
    required this.id,
    required this.eventId,
    required this.userId,
    required this.userName,
    required this.status,
    required this.registeredAt,
    this.cancelledAt,
    this.cancellationReason,
  });

  bool get isActive => status == RegistrationStatus.confirmed;
  bool get isCancelled => status == RegistrationStatus.cancelled;
  bool get isPending => status == RegistrationStatus.pending;

  @override
  List<Object?> get props => [
        id,
        eventId,
        userId,
        userName,
        status,
        registeredAt,
        cancelledAt,
        cancellationReason,
      ];
}

/// Registration status enum
enum RegistrationStatus {
  pending,
  confirmed,
  cancelled,
  waitlisted;

  static RegistrationStatus fromString(String value) {
    return RegistrationStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => RegistrationStatus.pending,
    );
  }
}
