import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/election.dart';
import '../repositories/election_repository.dart';

/// Use case for getting election details
class GetElectionDetailUseCase {
  final ElectionRepository repository;

  GetElectionDetailUseCase(this.repository);

  Future<Either<Failure, Election>> call(String electionId) {
    return repository.getElectionById(electionId);
  }
}
