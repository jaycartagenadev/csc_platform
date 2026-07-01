import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/election.dart';
import '../bloc/elections_bloc.dart';
import '../bloc/elections_event.dart';
import '../bloc/elections_state.dart';

/// Page to display election results with rankings
class ElectionResultPage extends StatefulWidget {
  final String electionId;

  const ElectionResultPage({super.key, required this.electionId});

  @override
  State<ElectionResultPage> createState() => _ElectionResultPageState();
}

class _ElectionResultPageState extends State<ElectionResultPage> {
  @override
  void initState() {
    super.initState();
    // Request election results when page loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<ElectionsBloc>().add(
          ElectionResultsRequested(electionId: widget.electionId),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Election Results'),
        elevation: 0,
      ),
      body: BlocBuilder<ElectionsBloc, ElectionsState>(
        builder: (context, state) {
          if (state is ElectionResultsLoading) {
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
                        ElectionResultsRequested(electionId: widget.electionId),
                      );
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is ElectionResultsLoaded) {
            return _buildElectionResults(context, state.election);
          }

          // Default loading
          return const Center(child: CircularProgressIndicator());
        },
      ),
    );
  }

  Widget _buildElectionResults(BuildContext context, Election election) {
    return CustomScrollView(
      slivers: [
        // Election header
        SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                ],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.how_to_vote,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            election.status.name.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  election.title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (election.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    election.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Results info banner
        SliverToBoxAdapter(
          child: Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.verified, color: Colors.green.shade700, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Final Results',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.green.shade700,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'Winners are ranked by vote count',
                        style: TextStyle(
                          color: Colors.green.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Results by position
        SliverList(
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final position = election.positions[index];
              return _buildPositionResults(context, position, index + 1);
            },
            childCount: election.positions.length,
          ),
        ),
      ],
    );
  }

  Widget _buildPositionResults(
    BuildContext context,
    Position position,
    int positionNumber,
  ) {
    // Sort candidates by vote count (highest first)
    final sortedCandidates = List<Candidate>.from(position.candidates)
      ..sort((a, b) {
        if (a.voteCount == b.voteCount) return 0;
        return b.voteCount.compareTo(a.voteCount);
      });

    // Number of winners is based on maxVotes (maxSelections)
    final maxWinners = position.maxVotes;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Position header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    '$positionNumber',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        position.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          maxWinners == 1 ? '1 Winner' : '$maxWinners Winners',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.blue.shade700,
                          ),
                        ),
                      ),
                      if (position.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          position.description!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // All candidates with results
          ...sortedCandidates.asMap().entries.map((entry) {
            final rank = entry.key + 1;
            final candidate = entry.value;
            final isWinner = rank <= maxWinners;
            return _buildCandidateResult(context, candidate, rank, isWinner, maxWinners);
          }),
        ],
      ),
    );
  }

  Widget _buildCandidateResult(
    BuildContext context,
    Candidate candidate,
    int rank,
    bool isWinner,
    int maxWinners,
  ) {
    // Helper function to get ordinal suffix
    String getOrdinalSuffix(int number) {
      if (number >= 11 && number <= 13) {
        return '${number}th';
      }
      switch (number % 10) {
        case 1:
          return '${number}st';
        case 2:
          return '${number}nd';
        case 3:
          return '${number}rd';
        default:
          return '${number}th';
      }
    }
    
    // Determine rank badge color based on position and winner status
    Color rankColor;
    String rankLabel = getOrdinalSuffix(rank);
    
    if (isWinner) {
      // Winner colors
      if (rank == 1) {
        rankColor = const Color(0xFFFFD700); // Gold
      } else if (rank == 2) {
        rankColor = const Color(0xFFC0C0C0); // Silver
      } else if (rank == 3) {
        rankColor = const Color(0xFFCD7F32); // Bronze
      } else {
        rankColor = Colors.green.shade400; // Green for other winners
      }
    } else {
      // Non-winner colors (grey)
      rankColor = Colors.grey.shade300;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade100),
        ),
        color: isWinner 
            ? Colors.green.shade50.withValues(alpha: 0.3)
            : Colors.transparent,
      ),
      child: Row(
        children: [
          // Rank badge
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: rankColor,
              shape: BoxShape.circle,
              boxShadow: isWinner ? [
                BoxShadow(
                  color: rankColor.withValues(alpha: 0.3),
                  blurRadius: 8,
                  spreadRadius: 2,
                ),
              ] : null,
            ),
            child: Center(
              child: Text(
                rankLabel,
                style: TextStyle(
                  color: isWinner ? Colors.white : Colors.grey.shade700,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Candidate photo
          Stack(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                backgroundImage: candidate.photoUrl != null
                    ? NetworkImage(candidate.photoUrl!)
                    : null,
                child: candidate.photoUrl == null
                    ? Text(
                        candidate.name[0].toUpperCase(),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      )
                    : null,
              ),
              // Winner crown for top winners
              if (isWinner && rank <= 3)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.emoji_events,
                      size: 16,
                      color: rank == 1 
                          ? const Color(0xFFFFD700)
                          : rank == 2 
                              ? const Color(0xFFC0C0C0)
                              : const Color(0xFFCD7F32),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 16),

          // Candidate info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        candidate.name,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isWinner ? null : Colors.grey.shade600,
                        ),
                      ),
                    ),
                    if (isWinner)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: rank <= 3 
                              ? Colors.amber.shade100 
                              : Colors.green.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.emoji_events,
                              size: 14,
                              color: rank <= 3 
                                  ? Colors.amber.shade700 
                                  : Colors.green.shade700,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'WINNER',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: rank <= 3 
                                    ? Colors.amber.shade700 
                                    : Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      ), 
                  ],
                ),
                if (candidate.bio != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    candidate.bio!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.how_to_vote, 
                      size: 16, 
                      color: isWinner ? Colors.green.shade600 : Colors.grey[600],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${candidate.voteCount} vote${candidate.voteCount == 1 ? '' : 's'}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isWinner ? Colors.green.shade700 : Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
