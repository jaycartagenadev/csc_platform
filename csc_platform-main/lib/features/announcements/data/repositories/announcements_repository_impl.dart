import 'package:dartz/dartz.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../domain/entities/announcement.dart';
import '../../domain/repositories/announcements_repository.dart';
import '../datasources/announcements_local_datasource.dart';
import '../datasources/announcements_remote_datasource.dart';

class AnnouncementsRepositoryImpl implements AnnouncementsRepository {
  final AnnouncementsRemoteDataSource remoteDataSource;
  final AnnouncementsLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  AnnouncementsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, List<Announcement>>> getAnnouncements({
    int page = 1,
    int limit = 20,
    String? searchQuery,
  }) async {
    if (await networkInfo.isConnected) {
      try {
        final announcements = await remoteDataSource.getAnnouncements(
          page: page,
          limit: limit,
          searchQuery: searchQuery,
        );
        // Cache first page
        if (page == 1) {
          await localDataSource.cacheAnnouncements(announcements);
        }
        return Right(announcements);
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      try {
        final cachedAnnouncements = await localDataSource.getCachedAnnouncements();
        return Right(cachedAnnouncements);
      } on CacheException {
        return const Left(CacheFailure(message: 'No cached announcements available'));
      }
    }
  }

  @override
  Future<Either<Failure, Announcement>> getAnnouncementById(String id) async {
    if (await networkInfo.isConnected) {
      try {
        final announcement = await remoteDataSource.getAnnouncementById(id);
        return Right(announcement);
      } on NotFoundException {
        return const Left(NotFoundFailure(message: 'Announcement not found'));
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      // Try to find in cache
      try {
        final cached = await localDataSource.getCachedAnnouncements();
        final announcement = cached.firstWhere(
          (a) => a.id == id,
          orElse: () => throw const CacheException(message: 'Not found in cache'),
        );
        return Right(announcement);
      } catch (e) {
        return const Left(NetworkFailure());
      }
    }
  }

  @override
  Future<Either<Failure, void>> markAsRead(String id) async {
    if (await networkInfo.isConnected) {
      try {
        await remoteDataSource.markAsRead(id);
        return const Right(null);
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      return const Left(NetworkFailure());
    }
  }

  @override
  Future<Either<Failure, int>> getUnreadCount() async {
    if (await networkInfo.isConnected) {
      try {
        final count = await remoteDataSource.getUnreadCount();
        return Right(count);
      } on AppException catch (e) {
        return Left(ServerFailure(message: e.message));
      }
    } else {
      return const Right(0);
    }
  }
}
