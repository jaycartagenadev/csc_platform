import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/election.dart';

/// Election model for Firestore serialization/deserialization
class ElectionModel extends Election {
  const ElectionModel({
    required super.id,
    required super.title,
    required super.description,
    required super.status,
    required super.startDate,
    required super.endDate,
    super.positions,
    super.hasVoted,
    super.totalVoters,
    super.currentVotes,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create from Firestore document
  factory ElectionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ElectionModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String? ?? '',
      status: _mapFirestoreStatus(data['status'] as String? ?? 'draft'),
      startDate: (data['startDate'] as Timestamp).toDate(),
      endDate: (data['endDate'] as Timestamp).toDate(),
      positions: [], // Positions loaded separately from subcollection
      hasVoted: false, // Computed separately
      totalVoters: data['totalVoters'] as int? ?? 0,
      currentVotes: data['totalVotes'] as int? ?? 0,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  /// Map Firestore status to ElectionStatus enum
  static ElectionStatus _mapFirestoreStatus(String status) {
    switch (status.toLowerCase()) {
      case 'active':
        return ElectionStatus.active;
      case 'pending':
      case 'upcoming':
        return ElectionStatus.upcoming;
      case 'completed':
        return ElectionStatus.completed;
      case 'ended':
        return ElectionStatus.ended;
      case 'cancelled':
        return ElectionStatus.cancelled;
      case 'draft':
      default:
        return ElectionStatus.draft;
    }
  }

  /// Create from JSON (for compatibility)
  factory ElectionModel.fromJson(Map<String, dynamic> json) {
    return ElectionModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      status: ElectionStatus.fromString(json['status'] as String? ?? 'draft'),
      startDate: json['startDate'] is Timestamp
          ? (json['startDate'] as Timestamp).toDate()
          : DateTime.parse(json['start_date'] as String),
      endDate: json['endDate'] is Timestamp
          ? (json['endDate'] as Timestamp).toDate()
          : DateTime.parse(json['end_date'] as String),
      positions:
          (json['positions'] as List<dynamic>?)
              ?.map((e) => PositionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      hasVoted: json['has_voted'] as bool? ?? false,
      totalVoters:
          json['total_voters'] as int? ?? json['totalVoters'] as int? ?? 0,
      currentVotes:
          json['current_votes'] as int? ?? json['totalVotes'] as int? ?? 0,
      createdAt: json['createdAt'] is Timestamp
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.parse(json['created_at'] as String),
      updatedAt: json['updatedAt'] is Timestamp
          ? (json['updatedAt'] as Timestamp).toDate()
          : DateTime.parse(json['updated_at'] as String),
    );
  }

  /// Create with updated positions and vote status
  ElectionModel copyWithPositionsAndVoteStatus({
    List<Position>? positions,
    bool? hasVoted,
  }) {
    return ElectionModel(
      id: id,
      title: title,
      description: description,
      status: status,
      startDate: startDate,
      endDate: endDate,
      positions: positions ?? this.positions,
      hasVoted: hasVoted ?? this.hasVoted,
      totalVoters: totalVoters,
      currentVotes: currentVotes,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'status': status.name,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate.toIso8601String(),
      'positions': positions.map((p) => (p as PositionModel).toJson()).toList(),
      'has_voted': hasVoted,
      'total_voters': totalVoters,
      'current_votes': currentVotes,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

/// Position model
class PositionModel extends Position {
  const PositionModel({
    required super.id,
    required super.title,
    super.description,
    super.maxVotes,
    super.candidates,
  });

  /// Create from Firestore document
  factory PositionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PositionModel(
      id: doc.id,
      title: data['title'] as String? ?? '',
      description: data['description'] as String?,
      maxVotes: data['maxSelections'] as int? ?? 1,
      candidates: [], // Candidates loaded separately from subcollection
    );
  }

  factory PositionModel.fromJson(Map<String, dynamic> json) {
    return PositionModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      maxVotes: json['max_votes'] as int? ?? json['maxSelections'] as int? ?? 1,
      candidates:
          (json['candidates'] as List<dynamic>?)
              ?.map((e) => CandidateModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  /// Create with candidates
  PositionModel copyWithCandidates(List<Candidate> candidates) {
    return PositionModel(
      id: id,
      title: title,
      description: description,
      maxVotes: maxVotes,
      candidates: candidates,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'max_votes': maxVotes,
      'candidates': candidates
          .map((c) => (c as CandidateModel).toJson())
          .toList(),
    };
  }
}

/// Candidate model
class CandidateModel extends Candidate {
  final String? party;
  final double votePercentage;
  final int rank;

  const CandidateModel({
    required super.id,
    required super.name,
    super.photoUrl,
    super.bio,
    super.platform,
    required super.positionId,
    super.voteCount,
    super.college,
    super.department,
    super.program,
    super.yearLevel,
    super.studentId,
    super.academicBackground,
    super.leadershipExperience,
    super.advocacyPoints,
    this.party,
    this.votePercentage = 0.0,
    this.rank = 0,
  });

  /// Create from Firestore document
  factory CandidateModel.fromFirestore(
    DocumentSnapshot doc,
    String positionId,
  ) {
    final data = doc.data() as Map<String, dynamic>;
    return CandidateModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      bio: data['bio'] as String?,
      platform: data['platform'] as String?,
      positionId: positionId,
      voteCount: data['votes'] as int? ?? 0,
      party: data['party'] as String?,
      votePercentage: (data['votePercentage'] as num?)?.toDouble() ?? 0.0,
      rank: data['rank'] as int? ?? 0,
      college: data['college'] as String?,
      department: data['department'] as String?,
      program: data['program'] as String?,
      yearLevel: data['yearLevel'] as String?,
      studentId: data['studentId'] as String?,
      academicBackground: data['academicBackground'] as String?,
      leadershipExperience: data['leadershipExperience'] as String?,
      advocacyPoints: (data['advocacyPoints'] as List<dynamic>?)?.cast<String>(),
    );
  }

  factory CandidateModel.fromJson(Map<String, dynamic> json) {
    return CandidateModel(
      id: json['id'] as String,
      name: json['name'] as String,
      photoUrl: json['photo_url'] as String? ?? json['photoUrl'] as String?,
      bio: json['bio'] as String?,
      platform: json['platform'] as String?,
      positionId:
          json['position_id'] as String? ?? json['positionId'] as String? ?? '',
      voteCount: json['vote_count'] as int? ?? json['votes'] as int? ?? 0,
      party: json['party'] as String?,
      votePercentage: (json['votePercentage'] as num?)?.toDouble() ?? 0.0,
      rank: json['rank'] as int? ?? 0,
      college: json['college'] as String?,
      department: json['department'] as String?,
      program: json['program'] as String?,
      yearLevel: json['yearLevel'] as String? ?? json['year_level'] as String?,
      studentId: json['studentId'] as String? ?? json['student_id'] as String?,
      academicBackground: json['academicBackground'] as String? ?? json['academic_background'] as String?,
      leadershipExperience: json['leadershipExperience'] as String? ?? json['leadership_experience'] as String?,
      advocacyPoints: (json['advocacyPoints'] as List<dynamic>?)?.cast<String>() ?? (json['advocacy_points'] as List<dynamic>?)?.cast<String>(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'photo_url': photoUrl,
      'bio': bio,
      'platform': platform,
      'position_id': positionId,
      'vote_count': voteCount,
      'party': party,
      'votePercentage': votePercentage,
      'rank': rank,
      'college': college,
      'department': department,
      'program': program,
      'yearLevel': yearLevel,
      'studentId': studentId,
      'academicBackground': academicBackground,
      'leadershipExperience': leadershipExperience,
      'advocacyPoints': advocacyPoints,
    };
  }
}
