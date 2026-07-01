import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/vote.dart';

/// Vote model for Firestore serialization/deserialization
class VoteModel extends Vote {
  const VoteModel({
    required super.id,
    required super.electionId,
    required super.positionId,
    required super.candidateId,
    required super.voterId,
    required super.votedAt,
  });

  /// Create from Firestore document
  factory VoteModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VoteModel(
      id: doc.id,
      electionId: data['electionId'] as String,
      positionId: data['positionId'] as String? ?? '',
      candidateId: data['candidateId'] as String,
      voterId: data['voterId'] as String,
      votedAt: data['timestamp'] != null 
          ? (data['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  factory VoteModel.fromJson(Map<String, dynamic> json) {
    return VoteModel(
      id: json['id'] as String,
      electionId: json['election_id'] as String? ?? json['electionId'] as String,
      positionId: json['position_id'] as String? ?? json['positionId'] as String? ?? '',
      candidateId: json['candidate_id'] as String? ?? json['candidateId'] as String,
      voterId: json['voter_id'] as String? ?? json['voterId'] as String,
      votedAt: json['voted_at'] != null
          ? DateTime.parse(json['voted_at'] as String)
          : json['timestamp'] is Timestamp
              ? (json['timestamp'] as Timestamp).toDate()
              : DateTime.now(),
    );
  }

  /// Convert to Firestore document data
  Map<String, dynamic> toFirestore() {
    return {
      'electionId': electionId,
      'positionId': positionId,
      'candidateId': candidateId,
      'voterId': voterId,
      'timestamp': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'election_id': electionId,
      'position_id': positionId,
      'candidate_id': candidateId,
      'voter_id': voterId,
      'voted_at': votedAt.toIso8601String(),
    };
  }
}

/// Vote submission model
class VoteSubmissionModel extends VoteSubmission {
  const VoteSubmissionModel({
    required super.electionId,
    required super.votes,
  });

  factory VoteSubmissionModel.fromEntity(VoteSubmission submission) {
    return VoteSubmissionModel(
      electionId: submission.electionId,
      votes: submission.votes,
    );
  }

  /// Convert to list of Firestore vote documents
  List<Map<String, dynamic>> toFirestoreVotes(String voterId) {
    return votes.entries.map((entry) {
      return {
        'electionId': electionId,
        'positionId': entry.key,
        'candidateId': entry.value,
        'voterId': voterId,
        'timestamp': FieldValue.serverTimestamp(),
      };
    }).toList();
  }

  Map<String, dynamic> toJson() {
    return {
      'election_id': electionId,
      'votes': votes.entries.map((e) {
        return {
          'position_id': e.key,
          'candidate_id': e.value,
        };
      }).toList(),
    };
  }
}
