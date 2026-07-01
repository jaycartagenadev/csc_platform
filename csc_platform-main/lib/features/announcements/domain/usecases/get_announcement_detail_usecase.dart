import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/announcement.dart';
import '../repositories/announcements_repository.dart';

/// Use case for getting announcement detail
class GetAnnouncementDetailUseCase {
  final AnnouncementsRepository repository;

  GetAnnouncementDetailUseCase(this.repository);

  Future<Either<Failure, Announcement>> call(String id) {
    return repository.getAnnouncementById(id);
  }
}
