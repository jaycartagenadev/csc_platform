import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/announcement_model.dart';

/// Remote data source for announcements using Firestore
abstract class AnnouncementsRemoteDataSource {
  Future<List<AnnouncementModel>> getAnnouncements({
    int page = 1,
    int limit = 20,
    String? searchQuery,
  });

  Future<AnnouncementModel> getAnnouncementById(String id);

  Future<void> markAsRead(String id);

  Future<int> getUnreadCount();

  /// Stream of announcements for real-time updates
  Stream<List<AnnouncementModel>> watchAnnouncements();

  /// Get high priority announcements
  Future<List<AnnouncementModel>> getHighPriorityAnnouncements();

  /// Get recent announcements
  Future<List<AnnouncementModel>> getRecentAnnouncements({int limit = 5});
}

class AnnouncementsRemoteDataSourceImpl implements AnnouncementsRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const String _userIdKey = 'current_user_id';

  AnnouncementsRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get current user ID for tracking read status
  Future<String?> _getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  @override
  Future<List<AnnouncementModel>> getAnnouncements({
    int page = 1,
    int limit = 20,
    String? searchQuery,
  }) async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('announcements')
        .get();

    var announcements = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => AnnouncementModel.fromFirestore(doc))
        .toList();

    // Sort by publishedAt descending
    announcements.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));

    // Filter by search query locally if provided
    if (searchQuery != null && searchQuery.isNotEmpty) {
      final searchLower = searchQuery.toLowerCase();
      announcements = announcements.where((announcement) {
        return announcement.title.toLowerCase().contains(searchLower) ||
            announcement.content.toLowerCase().contains(searchLower);
      }).toList();
    }

    // Load read status for each announcement
    final userId = await _getCurrentUserId();
    if (userId != null) {
      announcements = await Future.wait(
        announcements.map((announcement) async {
          final isRead = await _checkIfRead(announcement.id, userId);
          return announcement.copyWithRead(isRead);
        }),
      );
    }

    return announcements;
  }

  @override
  Future<AnnouncementModel> getAnnouncementById(String id) async {
    final doc = await _firestore.collection('announcements').doc(id).get();

    if (!doc.exists) {
      throw Exception('Announcement not found');
    }

    var announcement = AnnouncementModel.fromFirestore(doc);

    // Check read status
    final userId = await _getCurrentUserId();
    if (userId != null) {
      final isRead = await _checkIfRead(id, userId);
      announcement = announcement.copyWithRead(isRead);
    }

    return announcement;
  }

  @override
  Future<void> markAsRead(String id) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // Store read status in a user-specific subcollection or document
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('readAnnouncements')
        .doc(id)
        .set({
      'announcementId': id,
      'readAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<int> getUnreadCount() async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return 0;
    }

    // Get all announcements
    final announcementsSnapshot = await _firestore
        .collection('announcements')
        .where('isArchived', isEqualTo: false)
        .get();

    // Get read announcements for user
    final readSnapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('readAnnouncements')
        .get();

    final readIds = readSnapshot.docs.map((doc) => doc.id).toSet();

    // Count unread
    int unreadCount = 0;
    for (final doc in announcementsSnapshot.docs) {
      if (!readIds.contains(doc.id)) {
        unreadCount++;
      }
    }

    return unreadCount;
  }

  @override
  Stream<List<AnnouncementModel>> watchAnnouncements() {
    // Simple query to avoid composite index requirement
    return _firestore
        .collection('announcements')
        .snapshots()
        .map((snapshot) {
      var announcements = snapshot.docs
          .where((doc) {
            final data = doc.data();
            return data['isArchived'] != true;
          })
          .map((doc) => AnnouncementModel.fromFirestore(doc))
          .toList();
      
      // Sort by publishedAt descending
      announcements.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      
      return announcements;
    });
  }

  @override
  Future<List<AnnouncementModel>> getHighPriorityAnnouncements() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('announcements')
        .where('priority', isEqualTo: 'high')
        .get();

    var announcements = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => AnnouncementModel.fromFirestore(doc))
        .toList();
    
    // Sort by publishedAt descending
    announcements.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    
    return announcements;
  }

  @override
  Future<List<AnnouncementModel>> getRecentAnnouncements({int limit = 5}) async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('announcements')
        .get();

    var announcements = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => AnnouncementModel.fromFirestore(doc))
        .toList();
    
    // Sort by publishedAt descending
    announcements.sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
    
    // Take only the limit
    if (announcements.length > limit) {
      announcements = announcements.take(limit).toList();
    }
    
    return announcements;
  }

  /// Check if an announcement has been read by the user
  Future<bool> _checkIfRead(String announcementId, String userId) async {
    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('readAnnouncements')
        .doc(announcementId)
        .get();

    return doc.exists;
  }
}
