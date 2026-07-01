import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import '../router/app_router.dart';

/// Top-level background message handler (must be a top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background message received: ${message.messageId}');
}

/// Service for managing push notifications via FCM
class PushNotificationService {
  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final SharedPreferences _prefs;
  final FirebaseFirestore _firestore;

  static const String _fcmTokenKey = 'fcm_token';
  static const String _userIdKey = 'current_user_id';

  /// Android notification channel
  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'csc_platform_notifications',
    'CSC Platform Notifications',
    description: 'Notifications for announcements, events, and elections',
    importance: Importance.high,
    enableVibration: true,
    showBadge: true,
  );

  PushNotificationService({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    required SharedPreferences prefs,
    required FirebaseFirestore firestore,
  })  : _messaging = messaging ?? FirebaseMessaging.instance,
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin(),
        _prefs = prefs,
        _firestore = firestore;

  /// Initialize and set up FCM + local notifications
  Future<void> initialize() async {
    // Request notification permissions
    await _requestPermissions();

    // Create the Android notification channel
    await _createNotificationChannel();

    // Initialize local notifications plugin
    await _initLocalNotifications();

    // Get and save FCM token
    await _saveFcmToken();

    // Listen for token refreshes
    _messaging.onTokenRefresh.listen(_onTokenRefresh);

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Handle notification taps when app is in background/terminated
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Check if app was opened from a terminated-state notification
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage);
    }

    // Subscribe to topic for all users
    await _messaging.subscribeToTopic('all_users');

    debugPrint('PushNotificationService initialized');
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
      provisional: false,
    );

    debugPrint('Notification permission: ${settings.authorizationStatus}');
  }

  /// Create Android notification channel
  Future<void> _createNotificationChannel() async {
    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);
  }

  /// Initialize the local notifications plugin
  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );
  }

  /// Get and store FCM token, also save to Firestore user doc
  Future<void> _saveFcmToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        _prefs.setString(_fcmTokenKey, token);
        await _saveTokenToFirestore(token);
        debugPrint('FCM Token: $token');
      }
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
    }
  }

  /// On token refresh, update stored token
  Future<void> _onTokenRefresh(String token) async {
    _prefs.setString(_fcmTokenKey, token);
    await _saveTokenToFirestore(token);
    debugPrint('FCM Token refreshed: $token');
  }

  /// Save FCM token to the user's Firestore doc for targeted notifications
  Future<void> _saveTokenToFirestore(String token) async {
    final userId = _prefs.getString(_userIdKey);
    if (userId != null && userId.isNotEmpty) {
      try {
        await _firestore.collection('users').doc(userId).set({
          'fcmTokens': FieldValue.arrayUnion([token]),
          'lastTokenUpdate': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error saving FCM token to Firestore: $e');
      }
    }
  }

  /// Handle foreground messages — show local notification
  void _handleForegroundMessage(RemoteMessage message) {
    debugPrint('Foreground message: ${message.notification?.title}');

    final notification = message.notification;
    if (notification == null) return;

    _localNotifications.show(
      notification.hashCode,
      notification.title,
      notification.body,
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
      payload: jsonEncode(message.data),
    );
  }

  /// Handle notification tap when app comes from background
  void _handleNotificationTap(RemoteMessage message) {
    _navigateFromPayload(message.data);
  }

  /// Handle local notification tap
  void _onLocalNotificationTap(NotificationResponse response) {
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!) as Map<String, dynamic>;
        _navigateFromPayload(data);
      } catch (e) {
        debugPrint('Error parsing notification payload: $e');
      }
    }
  }

  /// Navigate to the appropriate page based on notification payload
  void _navigateFromPayload(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final id = data['id'] as String?;

    if (type == null || id == null) return;

    final context = AppRouter.navigatorKey.currentContext;
    if (context == null) return;

    switch (type) {
      case 'announcement':
        context.push('/announcements/$id');
        break;
      case 'event':
        context.push('/events/$id');
        break;
      case 'election':
        context.push('/elections/$id');
        break;
    }
  }

  /// Call this when a user logs in to associate their FCM token
  Future<void> onUserLogin() async {
    final token = _prefs.getString(_fcmTokenKey);
    if (token != null) {
      await _saveTokenToFirestore(token);
    }
  }

  /// Call this when a user logs out to remove their FCM token
  Future<void> onUserLogout() async {
    final userId = _prefs.getString(_userIdKey);
    final token = _prefs.getString(_fcmTokenKey);
    if (userId != null && token != null) {
      try {
        await _firestore.collection('users').doc(userId).update({
          'fcmTokens': FieldValue.arrayRemove([token]),
        });
      } catch (e) {
        debugPrint('Error removing FCM token: $e');
      }
    }
    await _messaging.unsubscribeFromTopic('all_users');
  }
}
