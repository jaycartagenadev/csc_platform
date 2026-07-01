import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/election.dart';
import '../bloc/elections_bloc.dart';
import '../bloc/elections_event.dart';
import '../bloc/elections_state.dart';
import '../widgets/position_section.dart';

/// Election detail and voting page
class ElectionDetailPage extends StatefulWidget {
  final String electionId;
  final bool skipInitialLoad;

  const ElectionDetailPage({
    super.key,
    required this.electionId,
    this.skipInitialLoad = false,
  });

  @override
  State<ElectionDetailPage> createState() => _ElectionDetailPageState();
}

class _ElectionDetailPageState extends State<ElectionDetailPage> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final bloc = context.read<ElectionsBloc>();

      if (!widget.skipInitialLoad) {
        // Request election details
        bloc.add(ElectionDetailRequested(electionId: widget.electionId));
      }
      // If skipInitialLoad=true, results request will happen in elections_page before navigation
    });
  }

  void _navigateToConfirmation(
    Election election,
    Map<String, List<String>> votes,
  ) {
    if (_isNavigating) return;
    _isNavigating = true;

    debugPrint('_navigateToConfirmation called, mounted: $mounted');

    // Use addPostFrameCallback to ensure navigation happens after the current frame
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        // Use GoRouter for navigation to work with declarative routing
        context.pushReplacement(
          '/elections/${election.id}/confirmation',
          extra: {'election': election, 'votes': votes},
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ElectionsBloc, ElectionsState>(
      listenWhen: (previous, current) {
        // Always listen for vote-related state changes
        return current is VotesSubmittedSuccess ||
            current is VotesSubmitError ||
            (current is ElectionDetailLoaded && current.election.hasEnded);
      },
      listener: (context, state) {
        debugPrint('🎧 ElectionDetailPage LISTENER: ${state.runtimeType}');

        // Handle vote submission success
        if (state is VotesSubmittedSuccess) {
          debugPrint(
            'VotesSubmittedSuccess received in listener, navigating...',
          );
          _navigateToConfirmation(state.election, state.votes);
          return;
        }

        // Handle vote submission error
        if (state is VotesSubmitError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
            ),
          );
          return;
        }

        // When election detail is loaded and it's completed, request results
        if (state is ElectionDetailLoaded && state.election.hasEnded) {
          debugPrint('📊 Election has ended, requesting results...');
          context.read<ElectionsBloc>().add(
            ElectionResultsRequested(electionId: widget.electionId),
          );
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('Election'),
          actions: [
            BlocBuilder<ElectionsBloc, ElectionsState>(
              builder: (context, state) {
                if (state is ElectionDetailLoaded && state.election.hasEnded) {
                  return TextButton.icon(
                    onPressed: () {
                      context.read<ElectionsBloc>().add(
                        ElectionResultsRequested(electionId: widget.electionId),
                      );
                    },
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Results'),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
        body: BlocBuilder<ElectionsBloc, ElectionsState>(
          buildWhen: (previous, current) {
            debugPrint(
              'ElectionDetailPage buildWhen - Previous: ${previous.runtimeType}, Current: ${current.runtimeType}',
            );
            // Rebuild for all state changes
            return true;
          },
          builder: (context, state) {
            debugPrint('ElectionDetailPage builder: ${state.runtimeType}');

            if (state is ElectionResultsLoaded) {
              debugPrint(
                '✅ Showing election results with ${state.election.positions.length} positions',
              );
              return _buildElectionResults(context, state);
            }

            if (state is ElectionResultsLoading) {
              debugPrint('⏳ Showing results loading');
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading election results...'),
                  ],
                ),
              );
            }

            if (state is ElectionDetailLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is ElectionDetailError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: AppColors.error),
                    const SizedBox(height: 16),
                    Text(state.message),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<ElectionsBloc>().add(
                          ElectionDetailRequested(
                            electionId: widget.electionId,
                          ),
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (state is ElectionDetailLoaded) {
              // For non-completed elections, show regular detail view
              if (!state.election.hasEnded) {
                return _buildElectionDetail(context, state);
              }

              // For completed elections, show loading while waiting for ElectionResultsLoaded state
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading election results...'),
                  ],
                ),
              );
            }

            if (state is ElectionResultsError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 64, color: AppColors.error),
                    const SizedBox(height: 16),
                    Text(state.message),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<ElectionsBloc>().add(
                          ElectionResultsRequested(
                            electionId: widget.electionId,
                          ),
                        );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            // Show loading for both VotesSubmitting and VotesSubmittedSuccess
            // The listener will handle navigation for VotesSubmittedSuccess
            if (state is VotesSubmitting || state is VotesSubmittedSuccess) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Submitting your vote...'),
                  ],
                ),
              );
            }

            debugPrint(
              '⚠️ Fallback - Unknown state in builder: ${state.runtimeType}',
            );
            return const Center(child: CircularProgressIndicator());
          },
        ),
        bottomNavigationBar: BlocBuilder<ElectionsBloc, ElectionsState>(
          builder: (context, state) {
            if (state is ElectionDetailLoaded && state.election.canVote) {
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 4,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: SafeArea(
                  child: ElevatedButton(
                    onPressed: () => _submitVotes(context, state),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: const Text('Submit Vote'),
                  ),
                ),
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  Widget _buildElectionResults(
    BuildContext context,
    ElectionResultsLoaded state,
  ) {
    final election = state.election;
    final dateFormat = DateFormat('MMM d, y • h:mm a');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      election.title,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Election Results',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.emoji_events, size: 40, color: Colors.amber[600]),
            ],
          ),
          const SizedBox(height: 8),

          // Status chip
          _buildStatusChip(context, election),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withValues(alpha: 0.1),
                  AppColors.primary.withValues(alpha: 0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.bar_chart, color: AppColors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Final Results',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Winners are marked with 🏆',
                        style: TextStyle(
                          color: AppColors.primary.withValues(alpha: 0.8),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Election info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(
                    Icons.play_arrow,
                    'Starts',
                    dateFormat.format(election.startDate),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.stop,
                    'Ends',
                    dateFormat.format(election.endDate),
                  ),
                  if (election.totalVoters > 0) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.people,
                      'Turnout',
                      '${election.currentVotes}/${election.totalVoters} (${election.turnoutPercentage.toStringAsFixed(1)}%)',
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Results header
          const SizedBox(height: 24),

          // Results by position
          ...election.positions.map(
            (position) => PositionResultsSection(position: position),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildElectionDetail(
    BuildContext context,
    ElectionDetailLoaded state,
  ) {
    final election = state.election;
    final dateFormat = DateFormat('MMM d, y • h:mm a');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Text(
            election.title,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // Status chip
          _buildStatusChip(context, election),
          const SizedBox(height: 16),

          // Election info
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(
                    Icons.play_arrow,
                    'Starts',
                    dateFormat.format(election.startDate),
                  ),
                  const SizedBox(height: 12),
                  _buildInfoRow(
                    Icons.stop,
                    'Ends',
                    dateFormat.format(election.endDate),
                  ),
                  if (election.totalVoters > 0) ...[
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.people,
                      'Turnout',
                      '${election.currentVotes}/${election.totalVoters} (${election.turnoutPercentage.toStringAsFixed(1)}%)',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Description
          Text(
            election.description,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),

          // Already voted message
          if (election.hasVoted && !election.hasEnded) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: AppColors.success),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'You have voted',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.success,
                          ),
                        ),
                        Text(
                          'Thank you for participating in this election.',
                          style: TextStyle(color: AppColors.success),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Positions and candidates
          if (election.canVote) ...[
            Text(
              'Cast Your Vote',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Select one candidate for each position.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
          ],

          // Show "Your Votes" header when user has already voted
          if (election.hasVoted && !election.hasEnded) ...[
            Text(
              'Your Votes',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Here are the candidates you voted for.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
          ],

          // Positions
          ...election.positions.map(
            (position) => PositionSection(
              position: position,
              selectedCandidateIds: state.selectedVotes[position.id] ?? [],
              votedCandidateIds: state.userVotes[position.id] ?? [],
              canVote: election.canVote,
              isUpcoming: election.isUpcoming,
              showVotedIndicator: election.hasVoted && !election.hasEnded,
              onCandidateSelected: (candidateId) {
                context.read<ElectionsBloc>().add(
                  CandidateSelected(
                    positionId: position.id,
                    candidateId: candidateId,
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 100), // Space for bottom button
        ],
      ),
    );
  }

  Widget _buildStatusChip(BuildContext context, election) {
    Color color;
    String text;

    if (election.isActive) {
      color = AppColors.electionActive;
      text = 'Active';
    } else if (election.isUpcoming) {
      color = AppColors.primary;
      text = 'Upcoming';
    } else if (election.hasEnded) {
      color = AppColors.electionClosed;
      text = 'Completed';
    } else {
      color = AppColors.accent;
      text = election.status.name;
    }

    return Chip(
      label: Text(text, style: const TextStyle(color: Colors.white)),
      backgroundColor: color,
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        Text('$label: ', style: TextStyle(color: Colors.grey[600])),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  void _submitVotes(BuildContext context, ElectionDetailLoaded state) {
    // Separate positions into voted and skipped
    final votedPositions = <Widget>[];
    final skippedPositions = <Widget>[];

    for (final position in state.election.positions) {
      final candidateIds = state.selectedVotes[position.id];

      if (candidateIds != null && candidateIds.isNotEmpty) {
        // Get all selected candidates for this position
        final selectedCandidates = position.candidates
            .where((c) => candidateIds.contains(c.id))
            .toList();

        votedPositions.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  position.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                ...selectedCandidates.map(
                  (candidate) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        // Candidate avatar
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.1,
                          ),
                          backgroundImage: candidate.photoUrl != null
                              ? NetworkImage(candidate.photoUrl!)
                              : null,
                          child: candidate.photoUrl == null
                              ? Text(
                                  candidate.name[0].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.primary,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        // Candidate name and check icon
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: AppColors.success,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      candidate.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (candidate.bio != null)
                                Text(
                                  candidate.bio!,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                            ],
                          ),
                        ),
                        // View credentials button
                        TextButton(
                          onPressed: () =>
                              _showCandidateCredentials(context, candidate),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: const Size(0, 28),
                          ),
                          child: const Text(
                            'View',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        skippedPositions.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.close, size: 16, color: Colors.grey.shade600),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${position.title}: No selection',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm Your Vote'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (votedPositions.isNotEmpty) ...[
                const Text(
                  'You are voting for:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                ...votedPositions,
              ],
              if (skippedPositions.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Positions you are not voting for:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 12),
                ...skippedPositions,
              ],
              const SizedBox(height: 16),
              Text(
                'This action cannot be undone.',
                style: TextStyle(
                  color: AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              context.read<ElectionsBloc>().add(
                VotesSubmitted(
                  electionId: state.election.id,
                  votes: state.selectedVotes,
                  election: state.election,
                ),
              );
            },
            child: const Text('Confirm Vote'),
          ),
        ],
      ),
    );
  }

  void _showCandidateCredentials(BuildContext context, Candidate candidate) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Credentials content
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Profile Header
                      Center(
                        child: Column(
                          children: [
                            // Profile Photo
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 55,
                                backgroundColor: AppColors.primary.withValues(
                                  alpha: 0.1,
                                ),
                                backgroundImage: candidate.photoUrl != null
                                    ? NetworkImage(candidate.photoUrl!)
                                    : null,
                                child: candidate.photoUrl == null
                                    ? Text(
                                        candidate.name[0].toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 44,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Full Name
                            Text(
                              candidate.name,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                              textAlign: TextAlign.center,
                            ),

                            // Position Running For
                            if (candidate.bio != null) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  candidate.bio!,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Basic Info Card
                      _buildCredentialCard(
                        context,
                        icon: Icons.school,
                        title: 'Student Information',
                        children: [
                          if (candidate.college != null ||
                              candidate.department != null ||
                              candidate.program != null)
                            _buildCredentialInfoRow(
                              context,
                              'College / Department',
                              candidate.college ??
                                  candidate.department ??
                                  candidate.program ??
                                  'Not specified',
                            ),
                          if (candidate.program != null &&
                              candidate.college != null)
                            _buildCredentialInfoRow(
                              context,
                              'Program',
                              candidate.program!,
                            ),
                          if (candidate.yearLevel != null)
                            _buildCredentialInfoRow(
                              context,
                              'Year Level',
                              candidate.yearLevel!,
                            ),
                          if (candidate.studentId != null)
                            _buildCredentialInfoRow(
                              context,
                              'Student ID',
                              candidate.studentId!,
                            ),
                          if (candidate.college == null &&
                              candidate.department == null &&
                              candidate.program == null &&
                              candidate.yearLevel == null &&
                              candidate.studentId == null)
                            Text(
                              'Student information not available',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Colors.grey[600],
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Academic Background
                      _buildCredentialCard(
                        context,
                        icon: Icons.menu_book,
                        title: 'Academic Background',
                        children: [
                          Text(
                            candidate.academicBackground ??
                                'No academic background information provided.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: candidate.academicBackground != null
                                      ? null
                                      : Colors.grey[600],
                                  fontStyle:
                                      candidate.academicBackground != null
                                      ? null
                                      : FontStyle.italic,
                                ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Leadership & Experience
                      _buildCredentialCard(
                        context,
                        icon: Icons.star,
                        title: 'Leadership & Experience',
                        children: [
                          Text(
                            candidate.leadershipExperience ??
                                'No leadership experience information provided.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: candidate.leadershipExperience != null
                                      ? null
                                      : Colors.grey[600],
                                  fontStyle:
                                      candidate.leadershipExperience != null
                                      ? null
                                      : FontStyle.italic,
                                ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Campaign Platform / Key Goals
                      _buildCredentialCard(
                        context,
                        icon: Icons.flag,
                        title: 'Campaign Platform',
                        children: [
                          Text(
                            candidate.platform ??
                                'No platform information provided.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: candidate.platform != null
                                      ? null
                                      : Colors.grey[600],
                                  fontStyle: candidate.platform != null
                                      ? null
                                      : FontStyle.italic,
                                ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Top Advocacy Points
                      _buildCredentialCard(
                        context,
                        icon: Icons.check_circle,
                        title: 'Key Advocacy Points',
                        children: [
                          if (candidate.advocacyPoints != null &&
                              candidate.advocacyPoints!.isNotEmpty)
                            ...candidate.advocacyPoints!.asMap().entries.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Center(
                                        child: Text(
                                          '${entry.key + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        entry.value,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            Text(
                              'No advocacy points listed.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Colors.grey[600],
                                    fontStyle: FontStyle.italic,
                                  ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),

              // Close button
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCredentialCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildCredentialInfoRow(
    BuildContext context,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
