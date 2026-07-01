import 'package:equatable/equatable.dart';

/// Base event class for Events feature
abstract class EventsEvent extends Equatable {
  const EventsEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch events list
class EventsFetchRequested extends EventsEvent {
  const EventsFetchRequested();
}

/// Load more events (pagination)
class EventsLoadMore extends EventsEvent {
  const EventsLoadMore();
}

/// Search events
class EventsSearchRequested extends EventsEvent {
  final String query;

  const EventsSearchRequested({required this.query});

  @override
  List<Object?> get props => [query];
}

/// Filter events by status
class EventsFilterByStatus extends EventsEvent {
  final String? status;

  const EventsFilterByStatus({this.status});

  @override
  List<Object?> get props => [status];
}

/// Request event details
class EventDetailRequested extends EventsEvent {
  final String eventId;

  const EventDetailRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Register for an event
class EventRegistrationRequested extends EventsEvent {
  final String eventId;

  const EventRegistrationRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Cancel event registration
class EventRegistrationCancelRequested extends EventsEvent {
  final String eventId;

  const EventRegistrationCancelRequested({required this.eventId});

  @override
  List<Object?> get props => [eventId];
}

/// Fetch user's registered events
class MyEventsRequested extends EventsEvent {
  const MyEventsRequested();
}
