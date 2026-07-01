import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/election_model.dart';
import '../models/vote_model.dart';
import '../../domain/entities/election.dart';

/// Remote data source interface for elections
abstract class ElectionRemoteDataSource {
  /// Get list of elections from Firestore
  Future<List<ElectionModel>> getElections({
    required int page,
    required int limit,
    ElectionStatus? status,
  });

  /// Get election details from Firestore
  Future<ElectionModel> getElectionById(String id);

  /// Get election results from Firestore
  Future<ElectionModel> getElectionResults(String id);

  /// Submit votes to Firestore
  Future<void> submitVotes(VoteSubmissionModel submission);

  /// Check if user has voted
  Future<bool> hasUserVoted(String electionId);

  /// Get user's votes for a specific election
  Future<Map<String, List<String>>> getUserVotes(String electionId);

  /// Get active elections
  Future<List<ElectionModel>> getActiveElections();

  /// Get upcoming elections
  Future<List<ElectionModel>> getUpcomingElections();

  /// Get completed elections
  Future<List<ElectionModel>> getCompletedElections();

  /// Stream of elections for real-time updates
  Stream<List<ElectionModel>> watchActiveElections();
}

/// Implementation of ElectionRemoteDataSource using Firestore
class ElectionRemoteDataSourceImpl implements ElectionRemoteDataSource {
  final FirebaseFirestore _firestore;
  static const String _userIdKey = 'current_user_id';
  
  // Cache for elections
  final Map<String, ElectionModel> _electionsCache = {};
  final Map<String, DateTime> _cacheTimestamps = {};
  final Map<String, List<ElectionModel>> _listCache = {};
  final Map<String, DateTime> _listCacheTimestamps = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  ElectionRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;
  
  /// Check if cache is valid for a specific key
  bool _isCacheValid(String key, Map<String, DateTime> timestamps) {
    if (!timestamps.containsKey(key)) return false;
    final timestamp = timestamps[key]!;
    return DateTime.now().difference(timestamp) < _cacheDuration;
  }
  
  /// Clear all caches
  void clearCache() {
    _electionsCache.clear();
    _cacheTimestamps.clear();
    _listCache.clear();
    _listCacheTimestamps.clear();
  }
  
  /// Clear cache for a specific election
  void clearElectionCache(String electionId) {
    _electionsCache.remove(electionId);
    _cacheTimestamps.remove(electionId);
  }

  /// Get the current user ID from SharedPreferences
  Future<String?> _getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userIdKey);
  }

  @override
  Future<List<ElectionModel>> getElections({
    required int page,
    required int limit,
    ElectionStatus? status,
  }) async {
    // Check cache first
    final cacheKey = 'elections_${status?.name ?? 'all'}_$page';
    if (_isCacheValid(cacheKey, _listCacheTimestamps)) {
      print('📦 Using cached elections list for: $cacheKey');
      return _listCache[cacheKey]!;
    }
    
    print('🌐 Fetching elections from Firestore');
    // Simple query without composite index requirement
    final snapshot = await _firestore
        .collection('elections')
        .get();

    var elections = <ElectionModel>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      // Filter out archived locally
      if (data['isArchived'] == true) continue;
      
      var election = ElectionModel.fromFirestore(doc);
      
      // Check and update status if needed
      await _checkAndUpdateElectionStatus(
        election.id,
        election.endDate,
        election.status.name,
      );
      
      // Reload election data if status was updated
      final now = DateTime.now();
      if (election.status == ElectionStatus.active && now.isAfter(election.endDate)) {
        final updatedDoc = await _firestore.collection('elections').doc(election.id).get();
        election = ElectionModel.fromFirestore(updatedDoc);
      }
      
      // Filter by status locally if specified
      if (status != null && election.status != status) continue;
      
      final electionWithPositions = await _loadPositionsForElection(election);
      final hasVoted = await hasUserVoted(election.id);
      final cachedElection = electionWithPositions.copyWithPositionsAndVoteStatus(
        hasVoted: hasVoted,
      );
      elections.add(cachedElection);
      
      // Cache individual election
      _electionsCache[election.id] = cachedElection;
      _cacheTimestamps[election.id] = DateTime.now();
    }

    // Sort by startDate descending
    elections.sort((a, b) => b.startDate.compareTo(a.startDate));
    
    // Cache the list
    _listCache[cacheKey] = elections;
    _listCacheTimestamps[cacheKey] = DateTime.now();

    return elections;
  }

  @override
  Future<ElectionModel> getElectionById(String id) async {
    // Check cache first
    if (_isCacheValid(id, _cacheTimestamps)) {
      print('📦 Using cached election: $id');
      return _electionsCache[id]!;
    }
    
    print('🌐 Fetching election from Firestore: $id');
    final doc = await _firestore.collection('elections').doc(id).get();

    if (!doc.exists) {
      throw Exception('Election not found');
    }

    var election = ElectionModel.fromFirestore(doc);
    
    // Check and update status if needed
    await _checkAndUpdateElectionStatus(
      election.id,
      election.endDate,
      election.status.name,
    );
    
    // Reload election data if status was updated
    final now = DateTime.now();
    if (election.status == ElectionStatus.active && now.isAfter(election.endDate)) {
      final updatedDoc = await _firestore.collection('elections').doc(id).get();
      election = ElectionModel.fromFirestore(updatedDoc);
    }
    
    final electionWithPositions = await _loadPositionsForElection(election);
    final hasVoted = await hasUserVoted(id);

    final cachedElection = electionWithPositions.copyWithPositionsAndVoteStatus(
      hasVoted: hasVoted,
    );
    
    // Cache the election
    _electionsCache[id] = cachedElection;
    _cacheTimestamps[id] = DateTime.now();
    
    return cachedElection;
  }

  @override
  Future<ElectionModel> getElectionResults(String id) async {
    print('🔍 Repository: Getting election results for election: $id');
    
    // Get the base election data
    final election = await getElectionById(id);

    // Get all results from the results subcollection
    final resultsSnapshot = await _firestore
        .collection('elections')
        .doc(id)
        .collection('results')
        .get();

    print('📊 Repository: Found ${resultsSnapshot.docs.length} documents in results subcollection');

    // Skip the _summary document and collect candidate results
    final resultsMap = <String, Map<String, dynamic>>{}; // candidateId -> results data

    for (final resultDoc in resultsSnapshot.docs) {
      // Skip the metadata document
      if (resultDoc.id == '_summary') {
        print('⏩ Repository: Skipping _summary document');
        continue;
      }

      final data = resultDoc.data();
      final candidateId = data['candidateId'] as String?;
      
      if (candidateId != null) {
        resultsMap[candidateId] = data;
        print('📈 Repository: Candidate ${data['candidateName']} - Rank: ${data['rank']}, Votes: ${data['votes']}, Percentage: ${data['votePercentage']}%');
      }
    }

    // Update candidates with results data
    final updatedPositions = election.positions.map((position) {
      final updatedCandidates = position.candidates.map((candidate) {
        final resultData = resultsMap[candidate.id];
        
        if (resultData != null) {
          // Use results from the results subcollection
          return CandidateModel(
            id: candidate.id,
            name: resultData['candidateName'] as String? ?? candidate.name,
            photoUrl: resultData['candidatePhotoUrl'] as String? ?? candidate.photoUrl,
            bio: candidate.bio,
            platform: candidate.platform,
            positionId: resultData['positionId'] as String? ?? candidate.positionId,
            voteCount: resultData['votes'] as int? ?? 0,
            party: resultData['party'] as String?,
            votePercentage: (resultData['votePercentage'] as num?)?.toDouble() ?? 0.0,
            rank: resultData['rank'] as int? ?? 0,
            college: candidate.college,
            department: candidate.department,
            program: candidate.program,
            yearLevel: candidate.yearLevel,
            studentId: candidate.studentId,
            academicBackground: candidate.academicBackground,
            leadershipExperience: candidate.leadershipExperience,
            advocacyPoints: candidate.advocacyPoints,
          );
        } else {
          // Fallback: no results data found for this candidate
          return CandidateModel(
            id: candidate.id,
            name: candidate.name,
            photoUrl: candidate.photoUrl,
            bio: candidate.bio,
            platform: candidate.platform,
            positionId: candidate.positionId,
            voteCount: 0,
            college: candidate.college,
            department: candidate.department,
            program: candidate.program,
            yearLevel: candidate.yearLevel,
            studentId: candidate.studentId,
            academicBackground: candidate.academicBackground,
            leadershipExperience: candidate.leadershipExperience,
            advocacyPoints: candidate.advocacyPoints,
          );
        }
      }).toList();

      // Sort candidates by rank (winners first)
      updatedCandidates.sort((a, b) {
        final aCandidateModel = a;
        final bCandidateModel = b;
        
        // If rank is 0, it means no rank (put at end)
        if (aCandidateModel.rank == 0) return 1;
        if (bCandidateModel.rank == 0) return -1;
        
        return aCandidateModel.rank.compareTo(bCandidateModel.rank);
      });

      return PositionModel(
        id: position.id,
        title: position.title,
        description: position.description,
        maxVotes: position.maxVotes,
        candidates: updatedCandidates,
      );
    }).toList();

    print('✅ Repository: Successfully got election results');
    return election.copyWithPositionsAndVoteStatus(
      positions: updatedPositions,
    );
  }

  @override
  Future<void> submitVotes(VoteSubmissionModel submission) async {
    print('📝 submitVotes: Starting...');
    final userId = await _getCurrentUserId();
    print('📝 submitVotes: Got userId: $userId');
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // Check if user has already voted
    print('📝 submitVotes: Checking if user has voted...');
    final hasVoted = await hasUserVoted(submission.electionId);
    print('📝 submitVotes: hasVoted: $hasVoted');
    if (hasVoted) {
      throw Exception('You have already voted in this election');
    }

    // Create a single vote document in the subcollection
    // Structure: elections/{electionId}/votes/{voterId}
    print('📝 submitVotes: Creating vote document...');
    final voteRef = _firestore
        .collection('elections')
        .doc(submission.electionId)
        .collection('votes')
        .doc(userId);

    await voteRef.set({
      'studentId': userId,
      'timestamp': FieldValue.serverTimestamp(),
      'selections': submission.votes, // Map<String, List<String>> { positionId: [candidateId1, candidateId2, ...] }
    });
    print('📝 submitVotes: Vote document created successfully');
    
    // Clear cache for this election after voting
    clearElectionCache(submission.electionId);
    _listCache.clear();
    _listCacheTimestamps.clear();
    print('📝 submitVotes: Cache cleared, done!');
  }

  @override
  Future<bool> hasUserVoted(String electionId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return false;
    }

    // Check if vote document exists in the subcollection
    final voteDoc = await _firestore
        .collection('elections')
        .doc(electionId)
        .collection('votes')
        .doc(userId)
        .get();

    return voteDoc.exists;
  }

  @override
  Future<Map<String, List<String>>> getUserVotes(String electionId) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    // Get vote document from subcollection
    final voteDoc = await _firestore
        .collection('elections')
        .doc(electionId)
        .collection('votes')
        .doc(userId)
        .get();

    if (!voteDoc.exists) {
      return {};
    }

    final data = voteDoc.data();
    if (data == null || !data.containsKey('selections')) {
      return {};
    }

    // Convert selections map to Map<String, List<String>>
    final selections = data['selections'] as Map<String, dynamic>;
    return selections.map((key, value) {
      // Handle both old format (single string) and new format (list)
      if (value is List) {
        return MapEntry(key, List<String>.from(value));
      } else {
        // Legacy support for single candidate selection
        return MapEntry(key, [value.toString()]);
      }
    });
  }

  @override
  Future<List<ElectionModel>> getActiveElections() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('elections')
        .where('status', isEqualTo: 'active')
        .get();

    final elections = <ElectionModel>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['isArchived'] == true) continue;
      
      final election = ElectionModel.fromFirestore(doc);
      final electionWithPositions = await _loadPositionsForElection(election);
      final hasVoted = await hasUserVoted(election.id);
      elections.add(electionWithPositions.copyWithPositionsAndVoteStatus(
        hasVoted: hasVoted,
      ));
    }

    // Sort by startDate descending
    elections.sort((a, b) => b.startDate.compareTo(a.startDate));

    return elections;
  }

  @override
  Future<List<ElectionModel>> getUpcomingElections() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('elections')
        .where('status', isEqualTo: 'pending')
        .get();

    final elections = <ElectionModel>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['isArchived'] == true) continue;
      
      final election = ElectionModel.fromFirestore(doc);
      final electionWithPositions = await _loadPositionsForElection(election);
      elections.add(electionWithPositions);
    }

    // Sort by startDate ascending
    elections.sort((a, b) => a.startDate.compareTo(b.startDate));

    return elections;
  }

  @override
  Future<List<ElectionModel>> getCompletedElections() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('elections')
        .where('status', isEqualTo: 'completed')
        .get();

    final elections = <ElectionModel>[];
    for (final doc in snapshot.docs) {
      final data = doc.data();
      if (data['isArchived'] == true) continue;
      
      final election = ElectionModel.fromFirestore(doc);
      final electionWithPositions = await _loadPositionsForElection(election);
      final hasVoted = await hasUserVoted(election.id);
      elections.add(electionWithPositions.copyWithPositionsAndVoteStatus(
        hasVoted: hasVoted,
      ));
    }

    // Sort by endDate descending
    elections.sort((a, b) => b.endDate.compareTo(a.endDate));

    return elections;
  }

  @override
  Stream<List<ElectionModel>> watchActiveElections() {
    // Simple query to avoid composite index requirement
    return _firestore
        .collection('elections')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .asyncMap((snapshot) async {
      final elections = <ElectionModel>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        if (data['isArchived'] == true) continue;
        
        final election = ElectionModel.fromFirestore(doc);
        final electionWithPositions = await _loadPositionsForElection(election);
        final hasVoted = await hasUserVoted(election.id);
        elections.add(electionWithPositions.copyWithPositionsAndVoteStatus(
          hasVoted: hasVoted,
        ));
      }
      // Sort by startDate descending
      elections.sort((a, b) => b.startDate.compareTo(a.startDate));
      return elections;
    });
  }

  /// Check and update election status if endDate has passed
  Future<void> _checkAndUpdateElectionStatus(String electionId, DateTime endDate, String currentStatus) async {
    final now = DateTime.now();
    
    // Only update if election is active and endDate has passed
    if (currentStatus.toLowerCase() == 'active' && now.isAfter(endDate)) {
      try {
        await _firestore
            .collection('elections')
            .doc(electionId)
            .update({
          'status': 'ended',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // Log error but don't throw - continue with current status
        print('Failed to update election status: $e');
      }
    }
  }

  /// Load positions and candidates for an election
  Future<ElectionModel> _loadPositionsForElection(ElectionModel election) async {
    // Check and update status if needed
    await _checkAndUpdateElectionStatus(
      election.id,
      election.endDate,
      election.status.name,
    );
    
    final positionsSnapshot = await _firestore
        .collection('elections')
        .doc(election.id)
        .collection('positions')
        .orderBy('order')
        .get();

    final positions = <PositionModel>[];
    for (final positionDoc in positionsSnapshot.docs) {
      final position = PositionModel.fromFirestore(positionDoc);

      // Load candidates for this position
      final candidatesSnapshot = await positionDoc.reference
          .collection('candidates')
          .get();

      final candidates = candidatesSnapshot.docs
          .map((doc) => CandidateModel.fromFirestore(doc, position.id))
          .toList();

      positions.add(position.copyWithCandidates(candidates));
    }

    return election.copyWithPositionsAndVoteStatus(positions: positions);
  }
}
