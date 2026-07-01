import '../models/election_model.dart';

/// Local data source interface for elections (caching)
abstract class ElectionLocalDataSource {
  /// Cache elections locally
  Future<void> cacheElections(List<ElectionModel> elections);

  /// Get cached elections
  Future<List<ElectionModel>> getCachedElections();

  /// Cache single election
  Future<void> cacheElection(ElectionModel election);

  /// Get cached election by id
  Future<ElectionModel?> getCachedElectionById(String id);

  /// Cache user votes
  Future<void> cacheUserVotes(String electionId, Map<String, List<String>> votes);

  /// Get cached user votes
  Future<Map<String, List<String>>?> getCachedUserVotes(String electionId);

  /// Cache vote status
  Future<void> cacheVoteStatus(String electionId, bool hasVoted);

  /// Get cached vote status
  Future<bool?> getCachedVoteStatus(String electionId);

  /// Clear all cached elections
  Future<void> clearCache();
}

/// Implementation of ElectionLocalDataSource using in-memory storage
class ElectionLocalDataSourceImpl implements ElectionLocalDataSource {
  // In-memory cache for now
  final Map<String, ElectionModel> _electionsCache = {};
  final Map<String, Map<String, List<String>>> _votesCache = {};
  final Map<String, bool> _voteStatusCache = {};

  ElectionLocalDataSourceImpl();

  @override
  Future<void> cacheElections(List<ElectionModel> elections) async {
    for (final election in elections) {
      _electionsCache[election.id] = election;
    }
  }

  @override
  Future<List<ElectionModel>> getCachedElections() async {
    return _electionsCache.values.toList();
  }

  @override
  Future<void> cacheElection(ElectionModel election) async {
    _electionsCache[election.id] = election;
  }

  @override
  Future<ElectionModel?> getCachedElectionById(String id) async {
    return _electionsCache[id];
  }

  @override
  Future<void> cacheUserVotes(String electionId, Map<String, List<String>> votes) async {
    _votesCache[electionId] = votes;
  }

  @override
  Future<Map<String, List<String>>?> getCachedUserVotes(String electionId) async {
    return _votesCache[electionId];
  }

  @override
  Future<void> cacheVoteStatus(String electionId, bool hasVoted) async {
    _voteStatusCache[electionId] = hasVoted;
  }

  @override
  Future<bool?> getCachedVoteStatus(String electionId) async {
    return _voteStatusCache[electionId];
  }

  @override
  Future<void> clearCache() async {
    _electionsCache.clear();
    _votesCache.clear();
    _voteStatusCache.clear();
  }
}
