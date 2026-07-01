import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event_model.dart';
import '../models/event_registration_model.dart';
import '../../domain/entities/event.dart';
import '../../domain/entities/event_registration.dart';

/// Remote data source interface for events
abstract class EventRemoteDataSource {
  /// Get list of events from Firestore
  Future<List<EventModel>> getEvents({
    required int page,
    required int limit,
    String? searchQuery,
    EventStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
  });

  /// Get event details from Firestore
  Future<EventModel> getEventById(String id);

  /// Get user's registered events from Firestore
  Future<List<EventModel>> getMyEvents({
    required int page,
    required int limit,
  });

  /// Register for an event (record attendance)
  Future<EventRegistrationModel> registerForEvent(String eventId);

  /// Cancel event registration
  Future<void> cancelRegistration(String eventId);

  /// Get registration status
  Future<EventRegistrationModel?> getRegistrationStatus(String eventId);

  /// Check if user has marked attendance
  Future<bool> hasMarkedAttendance(String eventId);

  /// Record attendance (check-in)
  Future<void> recordAttendance(String eventId);

  /// Get upcoming events
  Future<List<EventModel>> getUpcomingEvents();

  /// Get ongoing events
  Future<List<EventModel>> getOngoingEvents();

  /// Get events by category
  Future<List<EventModel>> getEventsByCategory(String category);

  /// Stream of events for real-time updates
  Stream<List<EventModel>> watchEvents();
}

/// Implementation of EventRemoteDataSource using Firestore
class EventRemoteDataSourceImpl implements EventRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const String _userIdKey = 'current_user_id';

  EventRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get the current user ID from SharedPreferences
  Future<String?> _getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  @override
  Future<List<EventModel>> getEvents({
    required int page,
    required int limit,
    String? searchQuery,
    EventStatus? status,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
  }) async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('events')
        .get();

    var events = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => EventModel.fromFirestore(doc))
        .toList();

    // Filter by category locally if provided
    if (category != null) {
      events = events.where((event) => event.category == category).toList();
    }

    // Filter by date range locally if provided
    if (startDate != null) {
      events = events.where((event) => 
          event.startDateTime.isAfter(startDate) || 
          event.startDateTime.isAtSameMomentAs(startDate)).toList();
    }

    if (endDate != null) {
      events = events.where((event) => 
          event.startDateTime.isBefore(endDate) || 
          event.startDateTime.isAtSameMomentAs(endDate)).toList();
    }

    // Sort by startDateTime ascending
    events.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));

    // Filter by search query locally if provided
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchLower = searchQuery.toLowerCase();
      events = events.where((event) {
        return event.title.toLowerCase().contains(searchLower) ||
            event.description.toLowerCase().contains(searchLower) ||
            event.location.toLowerCase().contains(searchLower);
      }).toList();
    }

    // Filter by status locally if provided
    if (status != null) {
      events = events.where((event) => event.status == status).toList();
    }

    return events;
  }

  @override
  Future<EventModel> getEventById(String id) async {
    final doc = await _firestore.collection('events').doc(id).get();

    if (!doc.exists) {
      throw Exception('Event not found');
    }

    return EventModel.fromFirestore(doc);
  }

  @override
  Future<List<EventModel>> getMyEvents({
    required int page,
    required int limit,
  }) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return [];
    }

    // Get all events and filter by user's attendance
    final eventsSnapshot = await _firestore
        .collection('events')
        .where('isArchived', isEqualTo: false)
        .get();

    final myEvents = <EventModel>[];

    for (final eventDoc in eventsSnapshot.docs) {
      final attendanceSnapshot = await eventDoc.reference
          .collection('attendance')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (attendanceSnapshot.docs.isNotEmpty) {
        myEvents.add(EventModel.fromFirestore(eventDoc));
      }
    }

    return myEvents;
  }

  @override
  Future<EventRegistrationModel> registerForEvent(String eventId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // Get user data from Firestore
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) {
      throw Exception('User not found');
    }
    final userData = userDoc.data()!;
    final userName = '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim();
    final userEmail = userData['email'] as String? ?? '';

    // Check if already registered
    final existingAttendance = await hasMarkedAttendance(eventId);
    if (existingAttendance) {
      throw Exception('Already registered for this event');
    }

    // Record attendance
    final attendanceRef = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .add({
      'eventId': eventId,
      'userId': userId,
      'userName': userName.isEmpty ? userEmail : userName,
      'userEmail': userEmail,
      'checkedInAt': FieldValue.serverTimestamp(),
      'checkedInBy': userId,
    });

    return EventRegistrationModel(
      id: attendanceRef.id,
      eventId: eventId,
      userId: userId,
      userName: userName.isEmpty ? userEmail : userName,
      status: RegistrationStatus.confirmed,
      registeredAt: DateTime.now(),
    );
  }

  @override
  Future<void> cancelRegistration(String eventId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final attendanceQuery = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .get();

    for (final doc in attendanceQuery.docs) {
      await doc.reference.delete();
    }
  }

  @override
  Future<EventRegistrationModel?> getRegistrationStatus(String eventId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return null;
    }

    final attendanceQuery = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();

    if (attendanceQuery.docs.isEmpty) {
      return null;
    }

    final doc = attendanceQuery.docs.first;
    final data = doc.data();

    return EventRegistrationModel(
      id: doc.id,
      eventId: eventId,
      userId: userId,
      userName: data['userName'] as String? ?? 'Unknown',
      status: RegistrationStatus.confirmed,
      registeredAt: data['checkedInAt'] != null
          ? (data['checkedInAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  @override
  Future<bool> hasMarkedAttendance(String eventId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return false;
    }

    final attendanceQuery = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();

    return attendanceQuery.docs.isNotEmpty;
  }

  @override
  Future<void> recordAttendance(String eventId) async {
    await registerForEvent(eventId);
  }

  @override
  Future<List<EventModel>> getUpcomingEvents() async {
    final now = DateTime.now();
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('events')
        .where('status', isEqualTo: 'scheduled')
        .get();

    var events = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => EventModel.fromFirestore(doc))
        .where((event) => event.startDateTime.isAfter(now))
        .toList();
    
    // Sort by startDateTime ascending
    events.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    
    return events;
  }

  @override
  Future<List<EventModel>> getOngoingEvents() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('events')
        .where('status', isEqualTo: 'ongoing')
        .get();

    return snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => EventModel.fromFirestore(doc))
        .toList();
  }

  @override
  Future<List<EventModel>> getEventsByCategory(String category) async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('events')
        .where('category', isEqualTo: category)
        .get();

    var events = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => EventModel.fromFirestore(doc))
        .toList();
    
    // Sort by startDateTime descending
    events.sort((a, b) => b.startDateTime.compareTo(a.startDateTime));
    
    return events;
  }

  @override
  Stream<List<EventModel>> watchEvents() {
    // Simple query to avoid composite index requirement
    return _firestore
        .collection('events')
        .snapshots()
        .map((snapshot) {
      var events = snapshot.docs
          .where((doc) {
            final data = doc.data();
            return data['isArchived'] != true;
          })
          .map((doc) => EventModel.fromFirestore(doc))
          .toList();
      
      // Sort by startDateTime ascending
      events.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
      
      return events;
    });
  }
}
