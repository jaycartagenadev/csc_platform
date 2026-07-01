import 'package:equatable/equatable.dart';
import '../../domain/entities/election.dart';

/// Base state class for Elections feature
abstract class ElectionsState extends Equatable {
  const ElectionsState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class ElectionsInitial extends ElectionsState {
  const ElectionsInitial();
}

/// Loading elections list
class ElectionsLoading extends ElectionsState {
  const ElectionsLoading();
}

/// Elections loaded successfully
class ElectionsLoaded extends ElectionsState {
  final List<Election> elections;
  final bool hasReachedMax;
  final int currentPage;
  final String? statusFilter;

  const ElectionsLoaded({
    required this.elections,
    this.hasReachedMax = false,
    this.currentPage = 1,
    this.statusFilter,
  });

  @override
  List<Object?> get props => [
        elections,
        hasReachedMax,
        currentPage,
        statusFilter,
      ];

  ElectionsLoaded copyWith({
    List<Election>? elections,
    bool? hasReachedMax,
    int? currentPage,
    String? statusFilter,
  }) {
    return ElectionsLoaded(
      elections: elections ?? this.elections,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
      statusFilter: statusFilter ?? this.statusFilter,
    );
  }
}

/// Error loading elections
class ElectionsError extends ElectionsState {
  final String message;

  const ElectionsError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Election detail loading
class ElectionDetailLoading extends ElectionsState {
  const ElectionDetailLoading();
}

/// Election detail loaded
class ElectionDetailLoaded extends ElectionsState {
  final Election election;
  final Map<String, List<String>> selectedVotes; // positionId -> List<candidateId> (for voting)
  final Map<String, List<String>> userVotes; // positionId -> List<candidateId> (already submitted votes)

  const ElectionDetailLoaded({
    required this.election,
    this.selectedVotes = const {},
    this.userVotes = const {},
  });

  @override
  List<Object?> get props => [election, selectedVotes, userVotes];

  ElectionDetailLoaded copyWith({
    Election? election,
    Map<String, List<String>>? selectedVotes,
    Map<String, List<String>>? userVotes,
  }) {
    return ElectionDetailLoaded(
      election: election ?? this.election,
      selectedVotes: selectedVotes ?? this.selectedVotes,
      userVotes: userVotes ?? this.userVotes,
    );
  }

  bool get isComplete =>
      election.positions.every((p) => selectedVotes.containsKey(p.id));
}

/// Error loading election detail
class ElectionDetailError extends ElectionsState {
  final String message;

  const ElectionDetailError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Submitting votes
class VotesSubmitting extends ElectionsState {
  final DateTime timestamp;
  
  VotesSubmitting() : timestamp = DateTime.now();

  @override
  List<Object?> get props => [timestamp];
}

/// Votes submitted successfully
class VotesSubmittedSuccess extends ElectionsState {
  final Election election;
  final Map<String, List<String>> votes; // positionId -> List<candidateId>
  final DateTime timestamp; // Unique timestamp to ensure state is distinct
  
  VotesSubmittedSuccess({
    required this.election,
    required this.votes,
  }) : timestamp = DateTime.now();

  @override
  List<Object?> get props => [election, votes, timestamp];
}

/// Error submitting votes
class VotesSubmitError extends ElectionsState {
  final String message;

  const VotesSubmitError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Loading election results
class ElectionResultsLoading extends ElectionsState {
  const ElectionResultsLoading();
}

/// Election results loaded
class ElectionResultsLoaded extends ElectionsState {
  final Election election;

  const ElectionResultsLoaded({required this.election});

  @override
  List<Object?> get props => [election];
}

/// Error loading election results
class ElectionResultsError extends ElectionsState {
  final String message;

  const ElectionResultsError({required this.message});

  @override
  List<Object?> get props => [message];
}
