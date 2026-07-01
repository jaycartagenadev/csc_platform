import 'package:equatable/equatable.dart';

/// Vote entity representing a user's vote
class Vote extends Equatable {
  final String id;
  final String electionId;
  final String positionId;
  final String candidateId;
  final String voterId;
  final DateTime votedAt;

  const Vote({
    required this.id,
    required this.electionId,
    required this.positionId,
    required this.candidateId,
    required this.voterId,
    required this.votedAt,
  });

  @override
  List<Object?> get props => [
        id,
        electionId,
        positionId,
        candidateId,
        voterId,
        votedAt,
      ];
}

/// Vote submission containing votes for all positions
class VoteSubmission extends Equatable {
  final String electionId;
  final Map<String, List<String>> votes; // positionId -> List<candidateId>

  const VoteSubmission({
    required this.electionId,
    required this.votes,
  });

  @override
  List<Object?> get props => [electionId, votes];
}
