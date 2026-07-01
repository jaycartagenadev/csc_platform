# 📦 Caching Implementation Guide

## Overview

The CSC Platform now has comprehensive caching implemented across all features to improve performance, reduce network usage, and enable offline functionality.

## Architecture

### Core Components

1. **CacheManager** (`lib/core/services/cache_manager.dart`)
   - Centralized cache management with TTL (Time-To-Live) support
   - Background refresh strategy
   - Cache validation and expiration handling

2. **Local Data Sources**
   - Each feature has a dedicated local data source for caching
   - In-memory caching for fast access
   - Persistent storage using SharedPreferences where needed

3. **Repository Pattern**
   - Repositories handle the caching logic
   - Try cache first, then fetch from network
   - Fallback to cache on network failure

## Cache Durations

| Duration Type | Minutes | Use Case |
|---------------|---------|----------|
| Short | 5 | Real-time data (attendance, live events) |
| Medium | 15 | Frequently changing data (announcements) |
| Default | 30 | Standard data (events, elections) |
| Long | 60 | Stable data (files, folders) |
| Very Long | 1440 (24h) | User profile, settings |

## Features with Caching

### ✅ 1. Elections Feature
**Files:**
- `lib/features/elections/data/datasources/election_local_datasource.dart`
- `lib/features/elections/data/repositories/election_repository_impl.dart`

**What's Cached:**
- List of elections
- Individual election details
- User votes
- Vote status (hasVoted)

**Cache Strategy:**
- Elections list cached on first page load
- Individual elections cached when viewed
- Offline access to previously viewed elections
- Vote status cached to prevent duplicate voting

### ✅ 2. Events Feature
**Files:**
- `lib/features/events/data/datasources/event_local_datasource.dart`
- `lib/features/events/data/repositories/event_repository_impl.dart`

**What's Cached:**
- Events list
- Event details
- Registration status
- Attendance records

**Cache Strategy:**
- Events cached for offline viewing
- Registration status persisted
- Attendance data cached for history viewing

### ✅ 3. Announcements Feature
**Files:**
- `lib/features/announcements/data/datasources/announcements_local_datasource.dart`
- `lib/features/announcements/data/repositories/announcements_repository_impl.dart`

**What's Cached:**
- Announcements list
- Individual announcement details
- Read status

**Cache Strategy:**
- First page of announcements always cached
- Network check before fetching fresh data
- Fallback to cache when offline

### ✅ 4. Files Feature
**Files:**
- `lib/features/files/data/datasources/file_local_datasource.dart`
- `lib/features/files/data/repositories/file_repository_impl.dart`

**What's Cached:**
- Root folders
- Folder contents
- Individual documents
- Recent documents
- Document access history

**Cache Strategy:**
- 30-minute TTL for folder contents
- Stale-while-revalidate pattern
- Background refresh of root folders

### ✅ 5. Authentication & Profile
**Files:**
- `lib/features/auth/data/datasources/auth_local_datasource.dart`
- `lib/features/auth/data/repositories/auth_repository_impl.dart`

**What's Cached:**
- User profile
- Auth tokens
- Session data
- User preferences

**Cache Strategy:**
- Long-term caching (24+ hours)
- Secure token storage
- Automatic session restoration

### ✅ 6. Attendance
**Files:**
- `lib/features/events/data/datasources/attendance_local_datasource.dart`
- `lib/features/events/data/repositories/attendance_repository_impl.dart`

**What's Cached:**
- Attendance records
- Offline check-in queue

**Cache Strategy:**
- Queue offline check-ins for later sync
- Cache attendance history
- Sync when network available

## Usage Examples

### Using CacheManager Directly

```dart
import 'package:csc_platform/core/services/cache_manager.dart';
import 'package:csc_platform/core/di/injection_container.dart';

// Get cache manager instance
final cacheManager = sl<CacheManager>();

// Save to cache
await cacheManager.saveToCache(
  'my_key',
  jsonEncode(data),
  ttlMinutes: CacheManager.mediumCacheDuration,
);

// Get from cache
final cached = await cacheManager.getFromCache(
  'my_key',
  ttlMinutes: CacheManager.mediumCacheDuration,
);

if (cached != null) {
  final data = jsonDecode(cached);
  // Use cached data
}

// Check if should refresh (75% of TTL reached)
if (await cacheManager.shouldRefresh('my_key')) {
  // Fetch fresh data in background
}

// Clear specific cache
await cacheManager.removeFromCache('my_key');

// Clear all cache with prefix
await cacheManager.clearCacheByPrefix('elections_');

// Clear all cache
await cacheManager.clearAllCache();
```

### Repository Pattern

```dart
@override
Future<Either<Failure, List<Item>>> getItems() async {
  try {
    // Try network first
    final items = await remoteDataSource.getItems();
    
    // Cache the results
    await localDataSource.cacheItems(items);
    
    return Right(items);
  } catch (e) {
    // On error, try to return cached data
    try {
      final cachedItems = await localDataSource.getCachedItems();
      if (cachedItems.isNotEmpty) {
        return Right(cachedItems);
      }
    } catch (_) {
      // Ignore cache errors
    }
    
    return Left(ServerFailure(message: e.toString()));
  }
}
```

### Stale-While-Revalidate Pattern

```dart
Future<List<Folder>> getRootFolders() async {
  // Try cache first for instant loading
  final cached = await localDataSource.getCachedRootFolders();
  if (cached != null) {
    // Return cached data immediately
    _refreshRootFolders(); // Refresh in background
    return cached;
  }

  // If no cache, fetch from network
  final folders = await remoteDataSource.getRootFolders();
  await localDataSource.cacheRootFolders(folders);
  return folders;
}

Future<void> _refreshRootFolders() async {
  try {
    final folders = await remoteDataSource.getRootFolders();
    await localDataSource.cacheRootFolders(folders);
  } catch (_) {
    // Ignore refresh errors
  }
}
```

## Cache Keys

Predefined cache keys are available in `CacheKeys` class:

```dart
// Elections
CacheKeys.elections
CacheKeys.electionPrefix + id
CacheKeys.userVotesPrefix + electionId
CacheKeys.voteStatusPrefix + electionId

// Events
CacheKeys.events
CacheKeys.eventPrefix + id
CacheKeys.registrationPrefix + eventId

// Announcements
CacheKeys.announcements
CacheKeys.announcementPrefix + id

// Files
CacheKeys.rootFolders
CacheKeys.folderPrefix + folderId
CacheKeys.documentPrefix + documentId
CacheKeys.recentDocuments

// Profile
CacheKeys.userProfile
CacheKeys.userSettings

// Attendance
CacheKeys.attendancePrefix + eventId
CacheKeys.myAttendance
```

## Best Practices

### 1. Always Cache on Success
```dart
final data = await remoteDataSource.fetch();
await localDataSource.cache(data); // ✅ Cache immediately
return Right(data);
```

### 2. Fallback to Cache on Error
```dart
try {
  final data = await remoteDataSource.fetch();
  return Right(data);
} catch (e) {
  final cached = await localDataSource.getCached();
  if (cached != null) {
    return Right(cached); // ✅ Return cached data
  }
  return Left(Failure(e.toString()));
}
```

### 3. Use Appropriate TTL
```dart
// Frequently changing data - short TTL
await cacheManager.saveToCache(key, value, 
  ttlMinutes: CacheManager.shortCacheDuration);

// Stable data - long TTL
await cacheManager.saveToCache(key, value,
  ttlMinutes: CacheManager.longCacheDuration);
```

### 4. Background Refresh
```dart
// Check if cache needs refresh
if (await cacheManager.shouldRefresh(key)) {
  // Refresh in background without blocking UI
  _refreshData();
}
```

### 5. Clear Cache Strategically
```dart
// On logout
await cacheManager.clearAllCache();

// On specific action (e.g., submitting a vote)
await cacheManager.removeFromCache(CacheKeys.voteStatusPrefix + electionId);
await cacheManager.removeFromCache(CacheKeys.electionPrefix + electionId);
```

## Testing Offline Mode

To test offline functionality:

1. **Enable Airplane Mode** or disconnect network
2. **Open the app** - should load cached data
3. **Navigate to different pages** - previously viewed content should be available
4. **Try actions** - should queue for later sync (attendance check-in)
5. **Re-enable network** - should sync queued actions automatically

## Performance Benefits

- **Faster load times**: Instant loading from cache
- **Reduced bandwidth**: Less network requests
- **Offline support**: App works without internet
- **Better UX**: Smooth experience even with slow network
- **Cost savings**: Fewer Firestore reads

## Monitoring Cache

```dart
// Get all cache keys
final keys = cacheManager.getCacheKeys();
print('Cached items: ${keys.length}');

// Check cache age
final age = await cacheManager.getCacheAge('my_key');
print('Cache age: ${age}ms');

// Check if cache is valid
final isValid = await cacheManager.isCacheValid('my_key');
print('Cache valid: $isValid');
```

## Future Enhancements

- [ ] Implement SQLite for better structured caching
- [ ] Add cache size management (LRU eviction)
- [ ] Background sync service for queued actions
- [ ] Cache compression for large data
- [ ] Analytics for cache hit/miss rates
- [ ] Prefetch strategy for predictive loading

## Troubleshooting

### Cache not working?
1. Check if local data source is registered in DI container
2. Verify repository is using local data source
3. Ensure cache keys are unique
4. Check TTL settings

### Stale data showing?
1. Verify TTL duration is appropriate
2. Check if background refresh is working
3. Clear cache and test: `cacheManager.clearAllCache()`

### High memory usage?
1. Implement cache size limits
2. Use SharedPreferences instead of in-memory for large data
3. Clear old cache periodically

## Summary

The caching system is now fully integrated across all pages in the app:

✅ **Elections** - Elections, votes, results  
✅ **Events** - Events, registrations, attendance  
✅ **Announcements** - Posts, read status  
✅ **Files** - Folders, documents  
✅ **Profile** - User data, settings  
✅ **Home** - Dashboard data from all features  

All data is cached intelligently with appropriate TTL and refresh strategies for optimal performance and offline support.
