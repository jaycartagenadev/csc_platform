import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/announcement.dart';

/// Announcements repository interface
abstract class AnnouncementsRepository {
  /// Get paginated list of announcements
  Future<Either<Failure, List<Announcement>>> getAnnouncements({
    int page = 1,
    int limit = 20,
    String? searchQuery,
  });

  /// Get announcement by ID
  Future<Either<Failure, Announcement>> getAnnouncementById(String id);

  /// Mark announcement as read
  Future<Either<Failure, void>> markAsRead(String id);

  /// Get unread count
  Future<Either<Failure, int>> getUnreadCount();
}
