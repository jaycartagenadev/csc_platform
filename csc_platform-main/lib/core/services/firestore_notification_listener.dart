import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import '../router/app_router.dart';

/// Listens to Firestore collections in real-time and shows local notifications
/// when new announcements, events, or elections are created.
/// Works without Cloud Functions — triggers while the app is alive.
class FirestoreNotificationListener {
  final FirebaseFirestore _firestore;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final SharedPreferences _prefs;

  static const String _lastAnnouncementKey = 'last_announcement_timestamp';
  static const String _lastEventKey = 'last_event_timestamp';
  static const String _lastElectionKey = 'last_election_timestamp';

  /// Notification channel (reuse the same one from PushNotificationService)
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'csc_platform_notifications',
    'CSC Platform Notifications',
    description: 'Notifications for announcements, events, and elections',
    importance: Importance.high,
    enableVibration: true,
    showBadge: true,
  );

  final List<StreamSubscription> _subscriptions = [];

  FirestoreNotificationListener({
    required FirebaseFirestore firestore,
    FlutterLocalNotificationsPlugin? localNotifications,
    required SharedPreferences prefs,
  })  : _firestore = firestore,
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin(),
        _prefs = prefs;

  /// Start listening to all collections
  void startListening() {
    _listenToAnnouncements();
    _listenToEvents();
    _listenToElections();
    debugPrint('FirestoreNotificationListener: started listening');
  }

  /// Stop all listeners
  void stopListening() {
    for (final sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
    debugPrint('FirestoreNotificationListener: stopped listening');
  }

  /// Listen for new announcements
  void _listenToAnnouncements() {
    final lastTimestamp = _prefs.getInt(_lastAnnouncementKey) ?? 0;
    final cutoff = lastTimestamp > 0
        ? Timestamp.fromMillisecondsSinceEpoch(lastTimestamp)
        : Timestamp.now();

    // Save current time as baseline to avoid notifying for old docs
    _prefs.setInt(_lastAnnouncementKey, Timestamp.now().millisecondsSinceEpoch);

    final sub = _firestore
        .collection('announcements')
        .where('createdAt', isGreaterThan: cutoff)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          final title = data['title'] as String? ?? 'New Announcement';
          final description =
              data['description'] as String? ?? data['content'] as String? ?? '';

          _showNotification(
            id: change.doc.id.hashCode,
            title: '📢 $title',
            body: description.length > 120
                ? '${description.substring(0, 120)}...'
                : description,
            payload: {'type': 'announcement', 'id': change.doc.id},
          );

          // Update last seen timestamp
          final createdAt = data['createdAt'] as Timestamp?;
          if (createdAt != null) {
            _prefs.setInt(
                _lastAnnouncementKey, createdAt.millisecondsSinceEpoch);
          }
        }
      }
    }, onError: (e) {
      debugPrint('Announcement listener error: $e');
    });

    _subscriptions.add(sub);
  }

  /// Listen for new events
  void _listenToEvents() {
    final lastTimestamp = _prefs.getInt(_lastEventKey) ?? 0;
    final cutoff = lastTimestamp > 0
        ? Timestamp.fromMillisecondsSinceEpoch(lastTimestamp)
        : Timestamp.now();

    _prefs.setInt(_lastEventKey, Timestamp.now().millisecondsSinceEpoch);

    final sub = _firestore
        .collection('events')
        .where('createdAt', isGreaterThan: cutoff)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          final title = data['title'] as String? ?? 'New Event';
          final description =
              data['description'] as String? ?? data['content'] as String? ?? '';

          _showNotification(
            id: change.doc.id.hashCode + 1000,
            title: '🎉 New Event: $title',
            body: description.length > 120
                ? '${description.substring(0, 120)}...'
                : description,
            payload: {'type': 'event', 'id': change.doc.id},
          );

          final createdAt = data['createdAt'] as Timestamp?;
          if (createdAt != null) {
            _prefs.setInt(_lastEventKey, createdAt.millisecondsSinceEpoch);
          }
        }
      }
    }, onError: (e) {
      debugPrint('Event listener error: $e');
    });

    _subscriptions.add(sub);
  }

  /// Listen for new or activated elections
  void _listenToElections() {
    final lastTimestamp = _prefs.getInt(_lastElectionKey) ?? 0;
    final cutoff = lastTimestamp > 0
        ? Timestamp.fromMillisecondsSinceEpoch(lastTimestamp)
        : Timestamp.now();

    _prefs.setInt(_lastElectionKey, Timestamp.now().millisecondsSinceEpoch);

    final sub = _firestore
        .collection('elections')
        .where('createdAt', isGreaterThan: cutoff)
        .snapshots()
        .listen((snapshot) {
      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final data = change.doc.data();
          if (data == null) continue;

          final title = data['title'] as String? ?? 'New Election';
          final description = data['description'] as String? ?? '';

          _showNotification(
            id: change.doc.id.hashCode + 2000,
            title: '🗳️ Election: $title',
            body: description.isNotEmpty
                ? (description.length > 120
                    ? '${description.substring(0, 120)}...'
                    : description)
                : 'A new election is now available. Cast your vote!',
            payload: {'type': 'election', 'id': change.doc.id},
          );

          final createdAt = data['createdAt'] as Timestamp?;
          if (createdAt != null) {
            _prefs.setInt(_lastElectionKey, createdAt.millisecondsSinceEpoch);
          }
        }
      }
    }, onError: (e) {
      debugPrint('Election listener error: $e');
    });

    _subscriptions.add(sub);
  }

  /// Show a local notification
  void _showNotification({
    required int id,
    required String title,
    required String body,
    required Map<String, String> payload,
  }) {
    debugPrint('Showing local notification: $title');

    _localNotifications.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(payload),
    );
  }
}
