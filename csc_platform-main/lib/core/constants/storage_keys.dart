/// Keys for local storage (SharedPreferences, Hive, etc.)
class StorageKeys {
  StorageKeys._();

  // Authentication
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  static const String userId = 'user_id';
  static const String userRole = 'user_role';
  static const String cachedCredentials = 'cached_credentials';

  // User
  static const String userProfile = 'user_profile';

  // Cache
  static const String cachedAnnouncements = 'cached_announcements';
  static const String cachedEvents = 'cached_events';
  static const String cachedElections = 'cached_elections';
  static const String pendingAttendance = 'pending_attendance';

  // Settings
  static const String themeMode = 'theme_mode';
  static const String notificationsEnabled = 'notifications_enabled';
  static const String lastSyncTime = 'last_sync_time';
}
