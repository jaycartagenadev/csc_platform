import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/vote.dart';
import '../repositories/election_repository.dart';

/// Use case for submitting votes
class SubmitVotesUseCase {
  final ElectionRepository repository;

  SubmitVotesUseCase(this.repository);

  Future<Either<Failure, void>> call(VoteSubmission submission) {
    return repository.submitVotes(submission);
  }
}
