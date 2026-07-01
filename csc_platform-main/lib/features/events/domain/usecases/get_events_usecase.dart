import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/event.dart';
import '../repositories/event_repository.dart';

/// Parameters for getting events
class GetEventsParams {
  final int page;
  final int limit;
  final String? searchQuery;
  final EventStatus? status;
  final DateTime? startDate;
  final DateTime? endDate;

  const GetEventsParams({
    required this.page,
    required this.limit,
    this.searchQuery,
    this.status,
    this.startDate,
    this.endDate,
  });
}

/// Use case for getting events
class GetEventsUseCase {
  final EventRepository repository;

  GetEventsUseCase(this.repository);

  Future<Either<Failure, List<Event>>> call(GetEventsParams params) {
    return repository.getEvents(
      page: params.page,
      limit: params.limit,
      searchQuery: params.searchQuery,
      status: params.status,
      startDate: params.startDate,
      endDate: params.endDate,
    );
  }
}
