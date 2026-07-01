import 'dart:async';

import 'package:equatable/equatable.dart';
import '../../domain/entities/election.dart';

/// Base event class for Elections feature
abstract class ElectionsEvent extends Equatable {
  const ElectionsEvent();

  @override
  List<Object?> get props => [];
}

/// Fetch elections list
class ElectionsFetchRequested extends ElectionsEvent {
  final String? status;
  final bool forceRefresh;

  const ElectionsFetchRequested({this.status, this.forceRefresh = false});

  @override
  List<Object?> get props => [status, forceRefresh];
}

/// Refresh elections with completer for pull-to-refresh
class ElectionsRefreshRequested extends ElectionsEvent {
  final String? status;
  final Completer<void>? completer;

  const ElectionsRefreshRequested({this.status, this.completer});

  @override
  List<Object?> get props => [status];
}

/// Load more elections (pagination)
class ElectionsLoadMore extends ElectionsEvent {
  const ElectionsLoadMore();
}

/// Request election details
class ElectionDetailRequested extends ElectionsEvent {
  final String electionId;

  const ElectionDetailRequested({required this.electionId});

  @override
  List<Object?> get props => [electionId];
}

/// Request election results
class ElectionResultsRequested extends ElectionsEvent {
  final String electionId;

  const ElectionResultsRequested({required this.electionId});

  @override
  List<Object?> get props => [electionId];
}

/// Select a candidate for a position
class CandidateSelected extends ElectionsEvent {
  final String positionId;
  final String? candidateId;

  const CandidateSelected({
    required this.positionId,
    required this.candidateId,
  });

  @override
  List<Object?> get props => [positionId, candidateId];
}

/// Submit votes for an election
class VotesSubmitted extends ElectionsEvent {
  final String electionId;
  final Map<String, List<String>> votes;
  final Election? election;

  const VotesSubmitted({
    required this.electionId,
    required this.votes,
    this.election,
  });

  @override
  List<Object?> get props => [electionId, votes, election];
}

/// Clear vote selections
class VoteSelectionsCleared extends ElectionsEvent {
  const VoteSelectionsCleared();
}

/// Restore cached elections list (when returning from detail page)
class ElectionsListRestoreRequested extends ElectionsEvent {
  const ElectionsListRestoreRequested();
}
