import 'package:equatable/equatable.dart';

/// Election entity
class Election extends Equatable {
  final String id;
  final String title;
  final String description;
  final ElectionStatus status;
  final DateTime startDate;
  final DateTime endDate;
  final List<Position> positions;
  final bool hasVoted;
  final int totalVoters;
  final int currentVotes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Election({
    required this.id,
    required this.title,
    required this.description,
    required this.status,
    required this.startDate,
    required this.endDate,
    this.positions = const [],
    this.hasVoted = false,
    this.totalVoters = 0,
    this.currentVotes = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isActive => status == ElectionStatus.active;
  bool get isUpcoming => status == ElectionStatus.upcoming;
  bool get hasEnded => status == ElectionStatus.completed || status == ElectionStatus.ended;
  bool get canVote => isActive && !hasVoted;
  double get turnoutPercentage =>
      totalVoters > 0 ? (currentVotes / totalVoters) * 100 : 0;

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        status,
        startDate,
        endDate,
        positions,
        hasVoted,
        totalVoters,
        currentVotes,
        createdAt,
        updatedAt,
      ];
}

/// Election status enum
enum ElectionStatus {
  draft,
  upcoming,
  active,
  ended,
  completed,
  cancelled;

  static ElectionStatus fromString(String value) {
    return ElectionStatus.values.firstWhere(
      (e) => e.name.toLowerCase() == value.toLowerCase(),
      orElse: () => ElectionStatus.draft,
    );
  }
}

/// Position in an election
class Position extends Equatable {
  final String id;
  final String title;
  final String? description;
  final int maxVotes;
  final List<Candidate> candidates;

  const Position({
    required this.id,
    required this.title,
    this.description,
    this.maxVotes = 1,
    this.candidates = const [],
  });

  @override
  List<Object?> get props => [id, title, description, maxVotes, candidates];
}

/// Candidate in an election
class Candidate extends Equatable {
  final String id;
  final String name;
  final String? photoUrl;
  final String? bio;
  final String? platform;
  final String positionId;
  final int voteCount;
  
  // Extended credential fields
  final String? college;
  final String? department;
  final String? program;
  final String? yearLevel;
  final String? studentId;
  final String? academicBackground;
  final String? leadershipExperience;
  final List<String>? advocacyPoints;

  const Candidate({
    required this.id,
    required this.name,
    this.photoUrl,
    this.bio,
    this.platform,
    required this.positionId,
    this.voteCount = 0,
    this.college,
    this.department,
    this.program,
    this.yearLevel,
    this.studentId,
    this.academicBackground,
    this.leadershipExperience,
    this.advocacyPoints,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        photoUrl,
        bio,
        platform,
        positionId,
        voteCount,
        college,
        department,
        program,
        yearLevel,
        studentId,
        academicBackground,
        leadershipExperience,
        advocacyPoints,
      ];
}
