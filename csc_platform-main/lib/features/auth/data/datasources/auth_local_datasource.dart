import '../../../../core/services/local_storage_service.dart';
import '../../../../core/constants/storage_keys.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/auth_result_model.dart';
import '../models/user_model.dart';

/// Local data source interface for authentication
abstract class AuthLocalDataSource {
  Future<void> cacheAuthResult(AuthResultModel authResult);
  Future<AuthResultModel?> getCachedAuthResult();
  Future<void> cacheUser(UserModel user);
  Future<UserModel?> getCachedUser();
  Future<void> clearCache();
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<bool> isAuthenticated();
}

/// Implementation of AuthLocalDataSource
class AuthLocalDataSourceImpl implements AuthLocalDataSource {
  final LocalStorageService storage;

  AuthLocalDataSourceImpl({required this.storage});

  @override
  Future<void> cacheAuthResult(AuthResultModel authResult) async {
    try {
      await storage.setString(StorageKeys.accessToken, authResult.accessToken);
      await storage.setString(StorageKeys.refreshToken, authResult.refreshToken);
      await storage.setString(StorageKeys.userId, authResult.user.id);
      await storage.setString(StorageKeys.userRole, authResult.user.role.name);
      
      // Cache the full auth result for offline login
      final userModel = UserModel.fromEntity(authResult.user);
      await storage.setJson(StorageKeys.cachedCredentials, {
        'user': userModel.toJson(),
        'access_token': authResult.accessToken,
        'refresh_token': authResult.refreshToken,
        'expires_at': authResult.expiresAt.toIso8601String(),
      });
    } catch (e) {
      throw CacheException(message: 'Failed to cache auth result', originalError: e);
    }
  }

  @override
  Future<AuthResultModel?> getCachedAuthResult() async {
    try {
      final json = storage.getJson(StorageKeys.cachedCredentials);
      if (json == null) return null;
      return AuthResultModel.fromJson(json);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> cacheUser(UserModel user) async {
    try {
      await storage.setJson(StorageKeys.userProfile, user.toJson());
    } catch (e) {
      throw CacheException(message: 'Failed to cache user', originalError: e);
    }
  }

  @override
  Future<UserModel?> getCachedUser() async {
    try {
      final json = storage.getJson(StorageKeys.userProfile);
      if (json == null) return null;
      return UserModel.fromJson(json);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearCache() async {
    await storage.remove(StorageKeys.accessToken);
    await storage.remove(StorageKeys.refreshToken);
    await storage.remove(StorageKeys.userId);
    await storage.remove(StorageKeys.userRole);
    await storage.remove(StorageKeys.userProfile);
    await storage.remove(StorageKeys.cachedCredentials);
  }

  @override
  Future<String?> getAccessToken() async {
    return storage.getString(StorageKeys.accessToken);
  }

  @override
  Future<String?> getRefreshToken() async {
    return storage.getString(StorageKeys.refreshToken);
  }

  @override
  Future<bool> isAuthenticated() async {
    final token = storage.getString(StorageKeys.accessToken);
    return token != null && token.isNotEmpty;
  }
}
