import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/event_registration.dart';
import '../repositories/event_repository.dart';

/// Use case for registering for an event
class RegisterForEventUseCase {
  final EventRepository repository;

  RegisterForEventUseCase(this.repository);

  Future<Either<Failure, EventRegistration>> call(String eventId) {
    return repository.registerForEvent(eventId);
  }
}
