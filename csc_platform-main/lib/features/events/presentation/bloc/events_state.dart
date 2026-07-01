import 'package:equatable/equatable.dart';
import '../../domain/entities/event.dart';
import '../../domain/entities/event_registration.dart';

/// Base state class for Events feature
abstract class EventsState extends Equatable {
  const EventsState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class EventsInitial extends EventsState {
  const EventsInitial();
}

/// Loading events list
class EventsLoading extends EventsState {
  const EventsLoading();
}

/// Events loaded successfully
class EventsLoaded extends EventsState {
  final List<Event> events;
  final bool hasReachedMax;
  final int currentPage;
  final String? searchQuery;
  final String? statusFilter;

  const EventsLoaded({
    required this.events,
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.searchQuery,
    this.statusFilter,
  });

  @override
  List<Object?> get props => [
        events,
        hasReachedMax,
        currentPage,
        searchQuery,
        statusFilter,
      ];

  EventsLoaded copyWith({
    List<Event>? events,
    bool? hasReachedMax,
    int? currentPage,
    String? searchQuery,
    String? statusFilter,
  }) {
    return EventsLoaded(
      events: events ?? this.events,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      searchQuery: searchQuery ?? this.searchQuery,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}

/// Error loading events
class EventsError extends EventsState {
  final String message;

  const EventsError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Event detail loading
class EventDetailLoading extends EventsState {
  const EventDetailLoading();
}

/// Event detail loaded
class EventDetailLoaded extends EventsState {
  final Event event;
  final EventRegistration? registration;

  const EventDetailLoaded({
    required this.event,
    this.registration,
  });

  @override
  List<Object?> get props => [event, registration];
}

/// Error loading event detail
class EventDetailError extends EventsState {
  final String message;

  const EventDetailError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Registration in progress
class EventRegistrationInProgress extends EventsState {
  const EventRegistrationInProgress();
}

/// Registration successful
class EventRegistrationSuccess extends EventsState {
  final EventRegistration registration;

  const EventRegistrationSuccess({required this.registration});

  @override
  List<Object?> get props => [registration];
}

/// Registration failed
class EventRegistrationError extends EventsState {
  final String message;

  const EventRegistrationError({required this.message});

  @override
  List<Object?> get props => [message];
}
