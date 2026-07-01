import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized cache management service with TTL support
class CacheManager {
  final SharedPreferences _prefs;
  static const String _timestampSuffix = '_timestamp';
  static const String _prefixCached = 'cached_';

  // Default cache durations (in minutes)
  static const int defaultCacheDuration = 30;
  static const int shortCacheDuration = 5;
  static const int mediumCacheDuration = 15;
  static const int longCacheDuration = 60;
  static const int veryLongCacheDuration = 1440; // 24 hours

  CacheManager(this._prefs);

  /// Save data to cache with timestamp
  Future<bool> saveToCache(String key, String value, {int? ttlMinutes}) async {
    final cacheKey = _prefixCached + key;
    final timestampKey = cacheKey + _timestampSuffix;
    final timestamp = DateTime.now().millisecondsSinceEpoch;

    final savedValue = await _prefs.setString(cacheKey, value);
    final savedTimestamp = await _prefs.setInt(timestampKey, timestamp);

    return savedValue && savedTimestamp;
  }

  /// Get data from cache if not stale
  Future<String?> getFromCache(String key, {int ttlMinutes = defaultCacheDuration}) async {
    final cacheKey = _prefixCached + key;
    final timestampKey = cacheKey + _timestampSuffix;

    final value = _prefs.getString(cacheKey);
    final timestamp = _prefs.getInt(timestampKey);

    if (value == null || timestamp == null) {
      return null;
    }

    // Check if cache is stale
    final cacheAge = DateTime.now().millisecondsSinceEpoch - timestamp;
    final maxAgeMs = ttlMinutes * 60 * 1000;

    if (cacheAge > maxAgeMs) {
      // Cache is stale, remove it
      await removeFromCache(key);
      return null;
    }

    return value;
  }

  /// Check if cache exists and is valid
  Future<bool> isCacheValid(String key, {int ttlMinutes = defaultCacheDuration}) async {
    final value = await getFromCache(key, ttlMinutes: ttlMinutes);
    return value != null;
  }

  /// Get cache age in milliseconds
  Future<int?> getCacheAge(String key) async {
    final cacheKey = _prefixCached + key;
    final timestampKey = cacheKey + _timestampSuffix;
    final timestamp = _prefs.getInt(timestampKey);

    if (timestamp == null) {
      return null;
    }

    return DateTime.now().millisecondsSinceEpoch - timestamp;
  }

  /// Remove specific cache entry
  Future<bool> removeFromCache(String key) async {
    final cacheKey = _prefixCached + key;
    final timestampKey = cacheKey + _timestampSuffix;

    final removedValue = await _prefs.remove(cacheKey);
    final removedTimestamp = await _prefs.remove(timestampKey);

    return removedValue && removedTimestamp;
  }

  /// Clear all cache with specific prefix
  Future<void> clearCacheByPrefix(String prefix) async {
    final keys = _prefs.getKeys();
    final cachePrefix = _prefixCached + prefix;

    for (final key in keys) {
      if (key.startsWith(cachePrefix)) {
        await _prefs.remove(key);
      }
    }
  }

  /// Clear all cache
  Future<void> clearAllCache() async {
    final keys = _prefs.getKeys();

    for (final key in keys) {
      if (key.startsWith(_prefixCached)) {
        await _prefs.remove(key);
      }
    }
  }

  /// Get all cache keys
  Set<String> getCacheKeys() {
    return _prefs.getKeys().where((key) => key.startsWith(_prefixCached)).toSet();
  }

  /// Background refresh strategy - mark cache for refresh if approaching TTL
  Future<bool> shouldRefresh(String key, {int ttlMinutes = defaultCacheDuration}) async {
    final cacheAge = await getCacheAge(key);
    if (cacheAge == null) {
      return true; // No cache, should fetch
    }

    // Refresh when cache is 75% of TTL
    final maxAgeMs = ttlMinutes * 60 * 1000;
    final refreshThreshold = (maxAgeMs * 0.75).toInt();

    return cacheAge > refreshThreshold;
  }
}

/// Cache keys constants
class CacheKeys {
  // Elections
  static const String elections = 'elections';
  static const String electionPrefix = 'election_';
  static const String userVotesPrefix = 'user_votes_';
  static const String voteStatusPrefix = 'vote_status_';

  // Events
  static const String events = 'events';
  static const String eventPrefix = 'event_';
  static const String registrationPrefix = 'registration_';

  // Announcements
  static const String announcements = 'announcements';
  static const String announcementPrefix = 'announcement_';

  // Files
  static const String rootFolders = 'root_folders';
  static const String folderPrefix = 'folder_';
  static const String documentPrefix = 'document_';
  static const String recentDocuments = 'recent_documents';

  // User/Profile
  static const String userProfile = 'user_profile';
  static const String userSettings = 'user_settings';

  // Attendance
  static const String attendancePrefix = 'attendance_';
  static const String myAttendance = 'my_attendance';
}
