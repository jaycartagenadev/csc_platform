import 'dart:convert';
import '../../../../core/services/local_storage_service.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/announcement_model.dart';

/// Local data source for announcements
abstract class AnnouncementsLocalDataSource {
  Future<List<AnnouncementModel>> getCachedAnnouncements();
  Future<void> cacheAnnouncements(List<AnnouncementModel> announcements);
  Future<void> clearCache();
}

class AnnouncementsLocalDataSourceImpl implements AnnouncementsLocalDataSource {
  final LocalStorageService storage;

  AnnouncementsLocalDataSourceImpl({required this.storage});

  @override
  Future<List<AnnouncementModel>> getCachedAnnouncements() async {
    try {
      final jsonString = storage.getString(StorageKeys.cachedAnnouncements);
      if (jsonString == null) return [];

      final list = jsonDecode(jsonString) as List<dynamic>;
      return list
          .map((json) => AnnouncementModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw CacheException(message: 'Failed to get cached announcements', originalError: e);
    }
  }

  @override
  Future<void> cacheAnnouncements(List<AnnouncementModel> announcements) async {
    try {
      final jsonList = announcements.map((e) => e.toJson()).toList();
      await storage.setString(StorageKeys.cachedAnnouncements, jsonEncode(jsonList));
    } catch (e) {
      throw CacheException(message: 'Failed to cache announcements', originalError: e);
    }
  }

  @override
  Future<void> clearCache() async {
    await storage.remove(StorageKeys.cachedAnnouncements);
  }
}
