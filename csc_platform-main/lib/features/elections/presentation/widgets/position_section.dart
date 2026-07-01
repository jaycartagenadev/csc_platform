import 'package:flutter/material.dart';
import '../../domain/entities/election.dart';
import 'candidate_card.dart';

/// Section widget for displaying a position and its candidates
class PositionSection extends StatelessWidget {
  final Position position;
  final List<String> selectedCandidateIds;
  final List<String> votedCandidateIds;
  final bool canVote;
  final bool isUpcoming;
  final bool showVotedIndicator;
  final Function(String) onCandidateSelected;

  const PositionSection({
    super.key,
    required this.position,
    this.selectedCandidateIds = const [],
    this.votedCandidateIds = const [],
    this.canVote = true,
    this.isUpcoming = false,
    this.showVotedIndicator = false,
    required this.onCandidateSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Position header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.badge,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        position.title,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(
                                context,
                              ).colorScheme.onPrimaryContainer,
                            ),
                      ),
                      if (position.description != null)
                        Text(
                          position.description!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withValues(alpha: 0.8),
                              ),
                        ),
                      if (position.maxVotes > 1 && canVote)
                        Text(
                          'Select up to ${position.maxVotes} candidates',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withValues(alpha: 0.7),
                                fontStyle: FontStyle.italic,
                              ),
                        ),
                    ],
                  ),
                ),
                if (selectedCandidateIds.isNotEmpty && canVote)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${selectedCandidateIds.length}/${position.maxVotes}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Candidates
          ...position.candidates.map(
            (candidate) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CandidateCard(
                candidate: candidate,
                isSelected: selectedCandidateIds.contains(candidate.id),
                isVoted: showVotedIndicator && votedCandidateIds.contains(candidate.id),
                canSelect: canVote,
                showCredentials: isUpcoming,
                onTap: () => onCandidateSelected(candidate.id),
              ),
            ),
          ),

          if (position.candidates.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No candidates for this position',
                style: TextStyle(color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}

/// Section widget for displaying position results
class PositionResultsSection extends StatelessWidget {
  final Position position;

  const PositionResultsSection({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    // Sort candidates by vote count
    final sortedCandidates = List<Candidate>.from(position.candidates)
      ..sort((a, b) => b.voteCount.compareTo(a.voteCount));

    final totalVotes = sortedCandidates.fold<int>(
      0,
      (sum, c) => sum + c.voteCount,
    );

    final winnerId = sortedCandidates.isNotEmpty
        ? sortedCandidates.first.id
        : null;

    // Calculate ranks (handling ties)
    int currentRank = 1;
    int previousVoteCount = -1;
    int sameRankCount = 0;

    final candidatesWithRanks = sortedCandidates.asMap().entries.map((entry) {
      final candidate = entry.value;

      if (candidate.voteCount != previousVoteCount) {
        currentRank += sameRankCount;
        sameRankCount = 1;
        previousVoteCount = candidate.voteCount;
      } else {
        sameRankCount++;
      }

      return MapEntry(candidate, currentRank);
    }).toList();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Position header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(Icons.badge, color: Colors.blue[900]),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    position.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Text(
                  '$totalVotes votes',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Candidates with results
          ...candidatesWithRanks.map(
            (entry) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: CandidateResultCard(
                candidate: entry.key,
                totalVotes: totalVotes,
                rank: entry.value,
                isWinner: entry.key.id == winnerId,
              ),
            ),
          ),

          if (position.candidates.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'No candidates for this position',
                style: TextStyle(color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}
