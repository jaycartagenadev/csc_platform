import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/event.dart';
import '../repositories/event_repository.dart';

/// Use case for getting event details
class GetEventDetailUseCase {
  final EventRepository repository;

  GetEventDetailUseCase(this.repository);

  Future<Either<Failure, Event>> call(String eventId) {
    return repository.getEventById(eventId);
  }
}
