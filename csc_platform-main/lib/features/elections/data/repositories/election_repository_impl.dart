import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/election.dart';
import '../../domain/entities/vote.dart';
import '../../domain/repositories/election_repository.dart';
import '../datasources/election_remote_datasource.dart';
import '../datasources/election_local_datasource.dart';
import '../models/vote_model.dart';

/// Implementation of ElectionRepository
class ElectionRepositoryImpl implements ElectionRepository {
  final ElectionRemoteDataSource remoteDataSource;
  final ElectionLocalDataSource localDataSource;

  ElectionRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<Election>>> getElections({
    required int page,
    required int limit,
    ElectionStatus? status,
    bool forceRefresh = false,
  }) async {
    try {
      // Clear cache if force refresh is requested
      if (forceRefresh && remoteDataSource is ElectionRemoteDataSourceImpl) {
        (remoteDataSource as ElectionRemoteDataSourceImpl).clearCache();
      }
      
      final elections = await remoteDataSource.getElections(
        page: page,
        limit: limit,
        status: status,
      );
      
      // Cache elections for offline access
      if (page == 1) {
        await localDataSource.cacheElections(elections);
      }
      
      return Right(elections);
    } catch (_) {
      // Try to get cached elections on network failure
      try {
        final cachedElections = await localDataSource.getCachedElections();
        if (cachedElections.isNotEmpty) {
          return Right(cachedElections);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: 'Failed to load elections'));
    }
  }

  @override
  Future<Either<Failure, Election>> getElectionById(String id) async {
    try {
      final election = await remoteDataSource.getElectionById(id);
      await localDataSource.cacheElection(election);
      return Right(election);
    } catch (_) {
      // Try to get cached election
      try {
        final cachedElection = await localDataSource.getCachedElectionById(id);
        if (cachedElection != null) {
          return Right(cachedElection);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: 'Failed to load election'));
    }
  }

  @override
  Future<Either<Failure, Election>> getElectionResults(String id) async {
    try {
      print('Repository: Getting election results for ID: $id');
      final election = await remoteDataSource.getElectionResults(id);
      print('Repository: Successfully got election results');
      return Right(election);
    } on Exception catch (e) {
      print('Repository: Error getting election results: $e');
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> submitVotes(VoteSubmission submission) async {
    try {
      await remoteDataSource.submitVotes(
        VoteSubmissionModel.fromEntity(submission),
      );
      return const Right(null);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, bool>> hasUserVoted(String electionId) async {
    try {
      final hasVoted = await remoteDataSource.hasUserVoted(electionId);
      await localDataSource.cacheVoteStatus(electionId, hasVoted);
      return Right(hasVoted);
    } catch (_) {
      // Try to get cached vote status
      try {
        final cachedStatus = await localDataSource.getCachedVoteStatus(electionId);
        if (cachedStatus != null) {
          return Right(cachedStatus);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: 'Failed to check vote status'));
    }
  }

  @override
  Future<Either<Failure, Map<String, List<String>>>> getUserVotes(String electionId) async {
    try {
      final votes = await remoteDataSource.getUserVotes(electionId);
      await localDataSource.cacheUserVotes(electionId, votes);
      return Right(votes);
    } catch (_) {
      // Try to get cached user votes
      try {
        final cachedVotes = await localDataSource.getCachedUserVotes(electionId);
        if (cachedVotes != null) {
          return Right(cachedVotes);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: 'Failed to load user votes'));
    }
  }

  @override
  Future<Either<Failure, List<Election>>> getActiveElections() async {
    try {
      final elections = await remoteDataSource.getActiveElections();
      await localDataSource.cacheElections(elections);
      return Right(elections);
    } catch (_) {
      // Try to get cached elections on network failure
      try {
        final cachedElections = await localDataSource.getCachedElections();
        if (cachedElections.isNotEmpty) {
          return Right(cachedElections);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: 'Failed to load active elections'));
    }
  }
}
