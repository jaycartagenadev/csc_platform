import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/entities/attendance.dart';
import '../../domain/entities/event_session.dart';
import '../models/attendance_model.dart';
import '../models/event_model.dart';

/// Remote data source interface for attendance
abstract class AttendanceRemoteDataSource {
  /// Check in to an event using QR code
  Future<AttendanceModel> checkInWithQR({
    required String eventId,
    required String qrData,
  });

  /// Check in to an event manually
  Future<AttendanceModel> checkInManually({
    required String eventId,
  });

  /// Check out from an event
  Future<AttendanceModel> checkOut(String eventId);

  /// Get attendance record for an event
  Future<AttendanceModel?> getMyAttendance(String eventId);

  /// Get all attendance records for the user
  Future<List<AttendanceModel>> getMyAttendanceHistory({
    required int page,
    required int limit,
  });

  /// Sync offline attendance records
  Future<List<AttendanceModel>> syncOfflineAttendance(
    List<Map<String, dynamic>> offlineRecords,
  );

  /// Record student attendance (officer action)
  Future<AttendanceModel> recordStudentAttendance({
    required String eventId,
    required String studentIdNumber,
    required String qrData,
  });

  /// Get all attendance records for an event
  Future<List<AttendanceModel>> getEventAttendance(String eventId);
}

/// Implementation of AttendanceRemoteDataSource using Firestore
class AttendanceRemoteDataSourceImpl implements AttendanceRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const String _userIdKey = 'current_user_id';

  AttendanceRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<String?> _getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  Future<Map<String, dynamic>?> _getCurrentUserData() async {
    final userId = await _getCurrentUserId();
    if (userId == null) return null;
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return null;
    return {'id': userId, ...userDoc.data()!};
  }

  @override
  Future<AttendanceModel> checkInWithQR({
    required String eventId,
    required String qrData,
  }) async {
    final userData = await _getCurrentUserData();
    if (userData == null) {
      throw Exception('User not authenticated');
    }

    final userId = userData['id'] as String;
    final userName = '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim();
    final userEmail = userData['email'] as String? ?? '';

    // Validate QR code matches the event
    if (!qrData.contains(eventId)) {
      throw Exception('Invalid QR code for this event');
    }

    final now = DateTime.now();
    final attendanceData = {
      'eventId': eventId,
      'userId': userId,
      'userName': userName.isEmpty ? userEmail : userName,
      'userEmail': userEmail,
      'checkedInAt': FieldValue.serverTimestamp(),
      'checkedInBy': userId,
      'checkInMethod': 'qr',
    };

    final docRef = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .add(attendanceData);

    return AttendanceModel(
      id: docRef.id,
      eventId: eventId,
      userId: userId,
      userName: userName.isEmpty ? userEmail : userName,
      checkInTime: now,
      checkInMethod: 'qr',
      status: AttendanceStatus.checkedIn,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<AttendanceModel> checkInManually({
    required String eventId,
  }) async {
    final userData = await _getCurrentUserData();
    if (userData == null) {
      throw Exception('User not authenticated');
    }

    final userId = userData['id'] as String;
    final userName = '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'.trim();
    final userEmail = userData['email'] as String? ?? '';

    final now = DateTime.now();
    final attendanceData = {
      'eventId': eventId,
      'userId': userId,
      'userName': userName.isEmpty ? userEmail : userName,
      'userEmail': userEmail,
      'checkedInAt': FieldValue.serverTimestamp(),
      'checkedInBy': userId,
      'checkInMethod': 'manual',
    };

    final docRef = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .add(attendanceData);

    return AttendanceModel(
      id: docRef.id,
      eventId: eventId,
      userId: userId,
      userName: userName.isEmpty ? userEmail : userName,
      checkInTime: now,
      checkInMethod: 'manual',
      status: AttendanceStatus.checkedIn,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<AttendanceModel> checkOut(String eventId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // Find existing attendance record
    final attendanceQuery = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .where('userId', isEqualTo: userId)
        .limit(1)
        .get();

    if (attendanceQuery.docs.isEmpty) {
      throw Exception('No check-in record found');
    }

    final doc = attendanceQuery.docs.first;
    await doc.reference.update({
      'checkedOutAt': FieldValue.serverTimestamp(),
    });

    final data = doc.data();
    final now = DateTime.now();
    final checkInTime = (data['checkedInAt'] as Timestamp?)?.toDate() ?? now;
    return AttendanceModel(
      id: doc.id,
      eventId: eventId,
      userId: userId,
      userName: data['userName'] as String? ?? 'Unknown',
      checkInTime: checkInTime,
      checkOutTime: now,
      status: AttendanceStatus.checkedOut,
      createdAt: checkInTime,
      updatedAt: now,
    );
  }

  @override
  Future<AttendanceModel?> getMyAttendance(String eventId) async {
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
    return AttendanceModel.fromFirestore(doc);
  }

  @override
  Future<List<AttendanceModel>> getMyAttendanceHistory({
    required int page,
    required int limit,
  }) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return [];
    }

    // Get all events and check attendance in each
    final eventsSnapshot = await _firestore.collection('events').get();
    final attendanceList = <AttendanceModel>[];

    for (final eventDoc in eventsSnapshot.docs) {
      final attendanceQuery = await eventDoc.reference
          .collection('attendance')
          .where('userId', isEqualTo: userId)
          .limit(1)
          .get();

      if (attendanceQuery.docs.isNotEmpty) {
        attendanceList.add(AttendanceModel.fromFirestore(attendanceQuery.docs.first));
      }
    }

    // Sort by check-in time descending
    attendanceList.sort((a, b) => 
        (b.checkInTime ?? DateTime.now()).compareTo(a.checkInTime ?? DateTime.now()));

    return attendanceList;
  }

  @override
  Future<List<AttendanceModel>> syncOfflineAttendance(
    List<Map<String, dynamic>> offlineRecords,
  ) async {
    final synced = <AttendanceModel>[];
    
    for (final record in offlineRecords) {
      try {
        final eventId = record['eventId'] as String;
        final userId = record['userId'] as String;
        final userName = record['userName'] as String? ?? 'Unknown';
        final now = DateTime.now();
        
        final docRef = await _firestore
            .collection('events')
            .doc(eventId)
            .collection('attendance')
            .add({
          ...record,
          'syncedAt': FieldValue.serverTimestamp(),
        });
        
        synced.add(AttendanceModel(
          id: docRef.id,
          eventId: eventId,
          userId: userId,
          userName: userName,
          checkInTime: record['checkInTime'] != null 
              ? DateTime.parse(record['checkInTime'] as String)
              : now,
          status: AttendanceStatus.checkedIn,
          createdAt: now,
          updatedAt: now,
        ));
      } catch (e) {
        // Skip failed records
        continue;
      }
    }
    
    return synced;
  }

  @override
  Future<AttendanceModel> recordStudentAttendance({
    required String eventId,
    required String studentIdNumber,
    required String qrData,
  }) async {
    // Get officer data (current user recording the attendance)
    final officerData = await _getCurrentUserData();
    if (officerData == null) {
      throw Exception('Officer not authenticated');
    }
    
    final officerId = officerData['id'] as String;
    
    // Get event data to check late check-in policy and sessions
    final eventDoc = await _firestore.collection('events').doc(eventId).get();
    if (!eventDoc.exists) {
      throw Exception('Event not found');
    }
    
    final event = EventModel.fromFirestore(eventDoc);
    
    // Determine current session (if multi-session event)
    String? sessionId;
    LateCheckInPolicy latePolicy = event.lateCheckInPolicy;
    Duration lateWindow = event.lateCheckInWindow ?? const Duration(minutes: 15);
    DateTime sessionStartTime = event.startDateTime;
    
    if (event.hasMultipleSessions && event.sessions.isNotEmpty) {
      final currentSession = event.currentSession;
      if (currentSession != null) {
        sessionId = currentSession.id;
        latePolicy = currentSession.lateCheckInPolicy;
        lateWindow = currentSession.lateCheckInWindow ?? const Duration(minutes: 15);
        sessionStartTime = currentSession.startDateTime;
      } else {
        throw Exception('No active session. Check-in is not available.');
      }
    }
    
    // Calculate if check-in is late
    final now = DateTime.now();
    final lateThreshold = sessionStartTime.add(lateWindow);
    final isLate = now.isAfter(lateThreshold);
    
    // Handle late check-in based on policy
    LateCheckInStatus? lateStatus;
    if (isLate) {
      switch (latePolicy) {
        case LateCheckInPolicy.notAllowed:
          throw Exception('Late check-in is not allowed for this event.');
        case LateCheckInPolicy.requiresApproval:
          lateStatus = LateCheckInStatus.pendingApproval;
          break;
        case LateCheckInPolicy.markAsLate:
          lateStatus = LateCheckInStatus.autoMarked;
          break;
        case LateCheckInPolicy.allowed:
          // No late status needed
          break;
      }
    }
    
    // Query for student by idNumber
    final studentQuery = await _firestore
        .collection('users')
        .where('idNumber', isEqualTo: studentIdNumber)
        .limit(1)
        .get();
    
    if (studentQuery.docs.isEmpty) {
      throw Exception('Student with ID $studentIdNumber not found');
    }
    
    final studentDoc = studentQuery.docs.first;
    final studentData = studentDoc.data();
    final studentId = studentDoc.id;
    final studentName = '${studentData['firstName'] ?? ''} ${studentData['lastName'] ?? ''}'.trim();
    final studentEmail = studentData['email'] as String? ?? '';
    final department = studentData['department'] as String? ?? '';

    // Check if student already has attendance for this event/session
    var existingQuery = _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .where('userId', isEqualTo: studentId);
    
    if (sessionId != null) {
      existingQuery = existingQuery.where('sessionId', isEqualTo: sessionId);
    }
    
    final existingAttendance = await existingQuery.limit(1).get();
    
    if (existingAttendance.docs.isNotEmpty) {
      final sessionInfo = sessionId != null ? ' for this session' : '';
      throw Exception('Student already has attendance recorded$sessionInfo');
    }

    // Validate QR code matches the event
    if (!qrData.contains(eventId)) {
      throw Exception('Invalid QR code for this event');
    }

    final attendanceData = {
      'eventId': eventId,
      'sessionId': sessionId,
      'userId': studentId,
      'userName': studentName.isEmpty ? studentEmail : studentName,
      'userEmail': studentEmail,
      'idNumber': studentIdNumber,
      'department': department,
      'checkedInAt': FieldValue.serverTimestamp(),
      'checkedInBy': officerId,
      'checkInMethod': 'officer_qr',
      'qrData': qrData,
      'isLate': isLate,
      'lateStatus': lateStatus?.toApiString(),
    };

    final docRef = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .add(attendanceData);

    return AttendanceModel(
      id: docRef.id,
      eventId: eventId,
      sessionId: sessionId,
      userId: studentId,
      userName: studentName.isEmpty ? studentEmail : studentName,
      checkInTime: now,
      checkInMethod: 'officer_qr',
      status: AttendanceStatus.checkedIn,
      isLate: isLate,
      lateStatus: lateStatus,
      createdAt: now,
      updatedAt: now,
    );
  }

  @override
  Future<List<AttendanceModel>> getEventAttendance(String eventId) async {
    final attendanceSnapshot = await _firestore
        .collection('events')
        .doc(eventId)
        .collection('attendance')
        .orderBy('checkedInAt', descending: true)
        .get();

    return attendanceSnapshot.docs
        .map((doc) => AttendanceModel.fromFirestore(doc))
        .toList();
  }
}
