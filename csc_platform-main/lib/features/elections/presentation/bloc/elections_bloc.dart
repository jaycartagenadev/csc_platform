import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/vote.dart';
import '../../domain/usecases/get_elections_usecase.dart';
import '../../domain/usecases/get_election_detail_usecase.dart';
import '../../domain/usecases/submit_votes_usecase.dart';
import '../../domain/repositories/election_repository.dart';
import '../../domain/entities/election.dart';
import 'elections_event.dart';
import 'elections_state.dart';

class ElectionsBloc extends Bloc<ElectionsEvent, ElectionsState> {
  final GetElectionsUseCase getElectionsUseCase;
  final GetElectionDetailUseCase getElectionDetailUseCase;
  final SubmitVotesUseCase submitVotesUseCase;
  final ElectionRepository electionRepository;

  static const int _pageSize = 20;

  // Cache the last loaded elections state to restore when returning from detail
  ElectionsLoaded? _cachedElectionsState;

  ElectionsBloc({
    required this.getElectionsUseCase,
    required this.getElectionDetailUseCase,
    required this.submitVotesUseCase,
    required this.electionRepository,
  }) : super(const ElectionsInitial()) {
    on<ElectionsFetchRequested>(_onFetchRequested);
    on<ElectionsRefreshRequested>(_onRefreshRequested);
    on<ElectionsLoadMore>(_onLoadMore);
    on<ElectionDetailRequested>(_onDetailRequested);
    on<ElectionResultsRequested>(_onResultsRequested);
    on<CandidateSelected>(_onCandidateSelected);
    on<VotesSubmitted>(_onVotesSubmitted);
    on<VoteSelectionsCleared>(_onSelectionsCleared);
    on<ElectionsListRestoreRequested>(_onListRestoreRequested);
  }

  /// Check if there's cached elections data available
  bool get hasCachedElections => _cachedElectionsState != null;

  /// Restore the cached elections list state
  void _onListRestoreRequested(
    ElectionsListRestoreRequested event,
    Emitter<ElectionsState> emit,
  ) {
    if (_cachedElectionsState != null) {
      emit(_cachedElectionsState!);
    } else {
      // No cache, trigger a fresh fetch
      add(const ElectionsFetchRequested(status: 'active'));
    }
  }

  Future<void> _onFetchRequested(
    ElectionsFetchRequested event,
    Emitter<ElectionsState> emit,
  ) async {
    emit(const ElectionsLoading());

    ElectionStatus? status;
    if (event.status != null) {
      status = ElectionStatus.fromString(event.status!);
    }

    final result = await getElectionsUseCase(
      GetElectionsParams(page: 1, limit: _pageSize, status: status),
    );

    result.fold(
      (failure) => emit(ElectionsError(message: failure.message)),
      (elections) {
        final loadedState = ElectionsLoaded(
          elections: elections,
          hasReachedMax: elections.length < _pageSize,
          currentPage: 1,
          statusFilter: event.status,
        );
        _cachedElectionsState = loadedState;
        emit(loadedState);
      },
    );
  }

  Future<void> _onRefreshRequested(
    ElectionsRefreshRequested event,
    Emitter<ElectionsState> emit,
  ) async {
    // Don't show loading indicator for refresh - keep current data visible
    ElectionStatus? status;
    if (event.status != null) {
      status = ElectionStatus.fromString(event.status!);
    }

    try {
      final result = await getElectionsUseCase(
        GetElectionsParams(page: 1, limit: _pageSize, status: status, forceRefresh: true),
      );

      result.fold(
        (failure) {
          // On error, keep current state and complete the refresh
          event.completer?.complete();
        },
        (elections) {
          final loadedState = ElectionsLoaded(
            elections: elections,
            hasReachedMax: elections.length < _pageSize,
            currentPage: 1,
            statusFilter: event.status,
          );
          _cachedElectionsState = loadedState;
          emit(loadedState);
          event.completer?.complete();
        },
      );
    } catch (e) {
      event.completer?.complete();
    }
  }

  Future<void> _onLoadMore(
    ElectionsLoadMore event,
    Emitter<ElectionsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! ElectionsLoaded || currentState.hasReachedMax) {
      return;
    }

    ElectionStatus? status;
    if (currentState.statusFilter != null) {
      status = ElectionStatus.fromString(currentState.statusFilter!);
    }

    final nextPage = currentState.currentPage + 1;
    final result = await getElectionsUseCase(
      GetElectionsParams(page: nextPage, limit: _pageSize, status: status),
    );

    result.fold(
      (failure) => emit(ElectionsError(message: failure.message)),
      (elections) {
        final loadedState = currentState.copyWith(
          elections: [...currentState.elections, ...elections],
          hasReachedMax: elections.length < _pageSize,
          currentPage: nextPage,
        );
        _cachedElectionsState = loadedState;
        emit(loadedState);
      },
    );
  }

  Future<void> _onDetailRequested(
    ElectionDetailRequested event,
    Emitter<ElectionsState> emit,
  ) async {
    emit(const ElectionDetailLoading());

    final result = await getElectionDetailUseCase(event.electionId);

    await result.fold(
      (failure) async => emit(ElectionDetailError(message: failure.message)),
      (election) async {
        // If user has already voted, fetch their votes
        Map<String, List<String>> userVotes = {};
        if (election.hasVoted) {
          final votesResult = await electionRepository.getUserVotes(election.id);
          votesResult.fold(
            (failure) => {}, // Ignore failure, just don't show votes
            (votes) => userVotes = votes,
          );
        }
        emit(ElectionDetailLoaded(election: election, userVotes: userVotes));
      },
    );
  }

  Future<void> _onResultsRequested(
    ElectionResultsRequested event,
    Emitter<ElectionsState> emit,
  ) async {
    print('BLoC: ElectionResultsRequested received for ID: ${event.electionId}');
    emit(const ElectionResultsLoading());
    print('BLoC: Emitted ElectionResultsLoading');

    final result = await electionRepository.getElectionResults(event.electionId);
    print('BLoC: Got result from repository: ${result.isRight() ? "success" : "failure"}');

    result.fold(
      (failure) {
        print('BLoC: Emitting ElectionResultsError: ${failure.message}');
        emit(ElectionResultsError(message: failure.message));
        print('BLoC: ElectionResultsError emitted');
      },
      (election) {
        print('BLoC: Emitting ElectionResultsLoaded with ${election.positions.length} positions');
        emit(ElectionResultsLoaded(election: election));
        print('BLoC: ElectionResultsLoaded emission completed');
        // Force a small delay to ensure state is propagated
        Future.delayed(const Duration(milliseconds: 100), () {
          print('BLoC: 100ms after ElectionResultsLoaded emission, current state: ${state.runtimeType}');
        });
      },
    );
  }

  void _onCandidateSelected(
    CandidateSelected event,
    Emitter<ElectionsState> emit,
  ) {
    final currentState = state;
    if (currentState is ElectionDetailLoaded) {
      final updatedVotes = Map<String, List<String>>.from(
        currentState.selectedVotes.map((key, value) => MapEntry(key, List<String>.from(value))),
      );
      
      // Get the position to check maxVotes
      final position = currentState.election.positions.firstWhere(
        (p) => p.id == event.positionId,
      );
      
      final currentSelections = updatedVotes[event.positionId] ?? [];
      
      // If candidateId is null, remove all selections for this position
      if (event.candidateId == null) {
        updatedVotes.remove(event.positionId);
      } else {
        // Check if candidate is already selected
        if (currentSelections.contains(event.candidateId)) {
          // Deselect the candidate
          currentSelections.remove(event.candidateId);
          if (currentSelections.isEmpty) {
            updatedVotes.remove(event.positionId);
          } else {
            updatedVotes[event.positionId] = currentSelections;
          }
        } else {
          // Select the candidate if not at max limit
          if (currentSelections.length < position.maxVotes) {
            final newSelections = List<String>.from(currentSelections)..add(event.candidateId!);
            updatedVotes[event.positionId] = newSelections;
          }
          // If at max limit and maxVotes is 1, replace the selection
          else if (position.maxVotes == 1) {
            updatedVotes[event.positionId] = [event.candidateId!];
          }
          // Otherwise, do nothing (already at max selections)
        }
      }
      
      emit(currentState.copyWith(selectedVotes: updatedVotes));
    }
  }

  Future<void> _onVotesSubmitted(
    VotesSubmitted event,
    Emitter<ElectionsState> emit,
  ) async {
    // Get current election from event first, then fall back to state
    final currentState = state;
    Election? currentElection = event.election;
    
    print('ElectionsBloc: _onVotesSubmitted called');
    print('ElectionsBloc: event.election is null: ${event.election == null}');
    
    if (currentElection == null && currentState is ElectionDetailLoaded) {
      currentElection = currentState.election;
      print('ElectionsBloc: Got election from state');
    }
    
    print('ElectionsBloc: currentElection is null: ${currentElection == null}');
    
    emit(VotesSubmitting());
    print('ElectionsBloc: VotesSubmitting emitted, current state: ${state.runtimeType}');

    try {
      final submission = VoteSubmission(
        electionId: event.electionId,
        votes: event.votes,
      );

      print('ElectionsBloc: Calling submitVotesUseCase...');
      final result = await submitVotesUseCase(submission);
      print('ElectionsBloc: submitVotesUseCase returned, isLeft: ${result.isLeft()}');

      if (result.isLeft()) {
        final failure = result.fold((l) => l, (r) => null);
        print('ElectionsBloc: Vote submission failed: ${failure?.message}');
        emit(VotesSubmitError(message: failure?.message ?? 'Unknown error'));
      } else {
        print('ElectionsBloc: Vote submission succeeded');
        if (currentElection != null) {
          print('ElectionsBloc: Emitting VotesSubmittedSuccess');
          emit(VotesSubmittedSuccess(
            election: currentElection,
            votes: event.votes,
          ));
          print('ElectionsBloc: VotesSubmittedSuccess emitted, current state: ${state.runtimeType}');
        } else {
          print('ElectionsBloc: currentElection is null, emitting error');
          emit(VotesSubmitError(message: 'Unable to confirm vote details'));
        }
      }
    } catch (e, stackTrace) {
      print('ElectionsBloc: Exception caught: $e');
      print('ElectionsBloc: Stack trace: $stackTrace');
      emit(VotesSubmitError(message: 'An unexpected error occurred: $e'));
    }
  }

  void _onSelectionsCleared(
    VoteSelectionsCleared event,
    Emitter<ElectionsState> emit,
  ) {
    final currentState = state;
    if (currentState is ElectionDetailLoaded) {
      emit(currentState.copyWith(selectedVotes: {}));
    }
  }
}
