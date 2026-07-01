import '../models/event_model.dart';
import '../models/event_registration_model.dart';

/// Local data source interface for events (caching)
abstract class EventLocalDataSource {
  /// Cache events locally
  Future<void> cacheEvents(List<EventModel> events);

  /// Get cached events
  Future<List<EventModel>> getCachedEvents();

  /// Cache single event
  Future<void> cacheEvent(EventModel event);

  /// Get cached event by id
  Future<EventModel?> getCachedEventById(String id);

  /// Cache registration status
  Future<void> cacheRegistration(EventRegistrationModel registration);

  /// Get cached registration status
  Future<EventRegistrationModel?> getCachedRegistration(String eventId);

  /// Clear all cached events
  Future<void> clearCache();
}

/// Implementation of EventLocalDataSource using in-memory storage
/// TODO: Replace with persistent storage (SharedPreferences, Hive, etc.)
class EventLocalDataSourceImpl implements EventLocalDataSource {
  // In-memory cache for now
  final Map<String, EventModel> _eventsCache = {};
  final Map<String, EventRegistrationModel> _registrationsCache = {};

  EventLocalDataSourceImpl();

  @override
  Future<void> cacheEvents(List<EventModel> events) async {
    for (final event in events) {
      _eventsCache[event.id] = event;
    }
  }

  @override
  Future<List<EventModel>> getCachedEvents() async {
    return _eventsCache.values.toList();
  }

  @override
  Future<void> cacheEvent(EventModel event) async {
    _eventsCache[event.id] = event;
  }

  @override
  Future<EventModel?> getCachedEventById(String id) async {
    return _eventsCache[id];
  }

  @override
  Future<void> cacheRegistration(EventRegistrationModel registration) async {
    _registrationsCache[registration.eventId] = registration;
  }

  @override
  Future<EventRegistrationModel?> getCachedRegistration(String eventId) async {
    return _registrationsCache[eventId];
  }

  @override
  Future<void> clearCache() async {
    _eventsCache.clear();
    _registrationsCache.clear();
  }
}
