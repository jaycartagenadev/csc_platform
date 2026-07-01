import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/announcement.dart';
import '../repositories/announcements_repository.dart';

/// Parameters for getting announcements
class GetAnnouncementsParams {
  final int page;
  final int limit;
  final String? searchQuery;

  const GetAnnouncementsParams({
    this.page = 1,
    this.limit = 20,
    this.searchQuery,
  });
}

/// Use case for getting announcements
class GetAnnouncementsUseCase {
  final AnnouncementsRepository repository;

  GetAnnouncementsUseCase(this.repository);

  Future<Either<Failure, List<Announcement>>> call(GetAnnouncementsParams params) {
    return repository.getAnnouncements(
      page: params.page,
      limit: params.limit,
      searchQuery: params.searchQuery,
    );
  }
}
