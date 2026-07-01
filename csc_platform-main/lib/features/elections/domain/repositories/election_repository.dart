import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/election.dart';
import '../entities/vote.dart';

/// Repository interface for elections
abstract class ElectionRepository {
  /// Get list of elections with pagination
  Future<Either<Failure, List<Election>>> getElections({
    required int page,
    required int limit,
    ElectionStatus? status,
    bool forceRefresh = false,
  });

  /// Get election details by id
  Future<Either<Failure, Election>> getElectionById(String id);

  /// Get election results (only available after election ends)
  Future<Either<Failure, Election>> getElectionResults(String id);

  /// Submit votes for an election
  Future<Either<Failure, void>> submitVotes(VoteSubmission submission);

  /// Check if user has voted in an election
  Future<Either<Failure, bool>> hasUserVoted(String electionId);

  /// Get user's votes for a specific election
  Future<Either<Failure, Map<String, List<String>>>> getUserVotes(String electionId);

  /// Get user's active elections (where they can vote)
  Future<Either<Failure, List<Election>>> getActiveElections();
}