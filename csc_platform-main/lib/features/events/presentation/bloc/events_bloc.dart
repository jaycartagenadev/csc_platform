import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/event.dart';
import '../../domain/usecases/get_events_usecase.dart';
import '../../domain/usecases/get_event_detail_usecase.dart';
import '../../domain/usecases/register_for_event_usecase.dart';
import '../../domain/repositories/event_repository.dart';
import 'events_event.dart';
import 'events_state.dart';

class EventsBloc extends Bloc<EventsEvent, EventsState> {
  final GetEventsUseCase getEventsUseCase;
  final GetEventDetailUseCase getEventDetailUseCase;
  final RegisterForEventUseCase registerForEventUseCase;
  final EventRepository eventRepository;

  static const int _pageSize = 20;

  EventsBloc({
    required this.getEventsUseCase,
    required this.getEventDetailUseCase,
    required this.registerForEventUseCase,
    required this.eventRepository,
  }) : super(const EventsInitial()) {
    on<EventsFetchRequested>(_onFetchRequested);
    on<EventsLoadMore>(_onLoadMore);
    on<EventsSearchRequested>(_onSearchRequested);
    on<EventsFilterByStatus>(_onFilterByStatus);
    on<EventDetailRequested>(_onDetailRequested);
    on<EventRegistrationRequested>(_onRegistrationRequested);
    on<EventRegistrationCancelRequested>(_onRegistrationCancelRequested);
  }

  Future<void> _onFetchRequested(
    EventsFetchRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventsLoading());

    final result = await getEventsUseCase(
      const GetEventsParams(page: 1, limit: _pageSize),
    );

    result.fold(
      (failure) => emit(EventsError(message: failure.message)),
      (events) => emit(EventsLoaded(
        events: events,
        hasReachedMax: events.length < _pageSize,
        currentPage: 1,
      )),
    );
  }

  Future<void> _onLoadMore(
    EventsLoadMore event,
    Emitter<EventsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! EventsLoaded || currentState.hasReachedMax) {
      return;
    }

    final nextPage = currentState.currentPage + 1;
    final result = await getEventsUseCase(
      GetEventsParams(
        page: nextPage,
        limit: _pageSize,
        searchQuery: currentState.searchQuery,
      ),
    );

    result.fold(
      (failure) => emit(EventsError(message: failure.message)),
      (events) => emit(currentState.copyWith(
        events: [...currentState.events, ...events],
        hasReachedMax: events.length < _pageSize,
        currentPage: nextPage,
      )),
    );
  }

  Future<void> _onSearchRequested(
    EventsSearchRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventsLoading());

    final result = await getEventsUseCase(
      GetEventsParams(
        page: 1,
        limit: _pageSize,
        searchQuery: event.query.isEmpty ? null : event.query,
      ),
    );

    result.fold(
      (failure) => emit(EventsError(message: failure.message)),
      (events) => emit(EventsLoaded(
        events: events,
        hasReachedMax: events.length < _pageSize,
        currentPage: 1,
        searchQuery: event.query.isEmpty ? null : event.query,
      )),
    );
  }

  Future<void> _onFilterByStatus(
    EventsFilterByStatus event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventsLoading());

    final result = await getEventsUseCase(
      const GetEventsParams(page: 1, limit: _pageSize),
    );

    result.fold(
      (failure) => emit(EventsError(message: failure.message)),
      (events) {
        // Filter events by Firestore status field
        List<Event> filteredEvents;
        switch (event.status) {
          case 'upcoming':
            filteredEvents = events.where((e) => e.status == EventStatus.published).toList();
            break;
          case 'ongoing':
            filteredEvents = events.where((e) => e.status == EventStatus.ongoing).toList();
            break;
          case 'past':
            filteredEvents = events.where((e) => e.status == EventStatus.completed).toList();
            break;
          default:
            filteredEvents = events;
        }
        
        emit(EventsLoaded(
          events: filteredEvents,
          hasReachedMax: true, // Filtered results don't paginate
          currentPage: 1,
          statusFilter: event.status,
        ));
      },
    );
  }

  Future<void> _onDetailRequested(
    EventDetailRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventDetailLoading());

    final result = await getEventDetailUseCase(event.eventId);

    await result.fold(
      (failure) async => emit(EventDetailError(message: failure.message)),
      (eventDetail) async {
        // Also fetch registration status
        final registrationResult = await eventRepository.getRegistrationStatus(event.eventId);
        registrationResult.fold(
          (_) => emit(EventDetailLoaded(event: eventDetail)),
          (registration) => emit(EventDetailLoaded(
            event: eventDetail,
            registration: registration,
          )),
        );
      },
    );
  }

  Future<void> _onRegistrationRequested(
    EventRegistrationRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventRegistrationInProgress());

    final result = await registerForEventUseCase(event.eventId);

    result.fold(
      (failure) => emit(EventRegistrationError(message: failure.message)),
      (registration) => emit(EventRegistrationSuccess(registration: registration)),
    );
  }

  Future<void> _onRegistrationCancelRequested(
    EventRegistrationCancelRequested event,
    Emitter<EventsState> emit,
  ) async {
    emit(const EventRegistrationInProgress());

    final result = await eventRepository.cancelRegistration(event.eventId);

    result.fold(
      (failure) => emit(EventRegistrationError(message: failure.message)),
      (_) {
        // Refresh event detail after cancellation
        add(EventDetailRequested(eventId: event.eventId));
      },
    );
  }
}
