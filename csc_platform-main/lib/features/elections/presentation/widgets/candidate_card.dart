import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/election.dart';

/// Candidate card widget
class CandidateCard extends StatelessWidget {
  final Candidate candidate;
  final bool isSelected;
  final bool isVoted;
  final bool canSelect;
  final bool showCredentials;
  final VoidCallback? onTap;

  const CandidateCard({
    super.key,
    required this.candidate,
    this.isSelected = false,
    this.isVoted = false,
    this.canSelect = true,
    this.showCredentials = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isHighlighted = isSelected || isVoted;
    final highlightColor = isVoted ? AppColors.success : Theme.of(context).colorScheme.primary;
    
    return Card(
      elevation: isHighlighted ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isHighlighted
              ? highlightColor
              : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: canSelect ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  // Photo with voted indicator
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundImage: candidate.photoUrl != null
                            ? NetworkImage(candidate.photoUrl!)
                            : null,
                        child: candidate.photoUrl == null
                            ? Text(
                                candidate.name.isNotEmpty
                                    ? candidate.name[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(fontSize: 24),
                              )
                            : null,
                      ),
                      if (isVoted)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              color: AppColors.success,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(
                              Icons.check,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),

                  // Info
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
                                    ),
                              ),
                            ),
                            if (isVoted)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                                ),
                                child: Text(
                                  'Your Vote',
                                  style: TextStyle(
                                    color: AppColors.success,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (candidate.bio != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            candidate.bio!,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: Colors.grey[600],
                                ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Selection indicator (only for voting mode)
                  if (canSelect)
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey[400]!,
                          width: 2,
                        ),
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Colors.transparent,
                      ),
                      child: isSelected
                          ? const Icon(
                              Icons.check,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                ],
              ),
              
              // View Credentials button - only show for upcoming elections
              if (showCredentials) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showCandidateCredentials(context, candidate),
                    icon: const Icon(Icons.info_outline, size: 16),
                    label: const Text('View Credentials'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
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
                                    color: AppColors.primary.withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 55,
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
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
                              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            
                            // Position Running For
                            if (candidate.bio != null) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  candidate.bio!,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                          if (candidate.college != null || candidate.department != null || candidate.program != null)
                            _buildInfoRow(
                              context,
                              'College / Department',
                              candidate.college ?? candidate.department ?? candidate.program ?? 'Not specified',
                            ),
                          if (candidate.program != null && candidate.college != null)
                            _buildInfoRow(context, 'Program', candidate.program!),
                          if (candidate.yearLevel != null)
                            _buildInfoRow(context, 'Year Level', candidate.yearLevel!),
                          if (candidate.studentId != null)
                            _buildInfoRow(context, 'Student ID', candidate.studentId!),
                          if (candidate.college == null && 
                              candidate.department == null && 
                              candidate.program == null && 
                              candidate.yearLevel == null &&
                              candidate.studentId == null)
                            Text(
                              'Student information not available',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
                            candidate.academicBackground ?? 'No academic background information provided.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: candidate.academicBackground != null ? null : Colors.grey[600],
                              fontStyle: candidate.academicBackground != null ? null : FontStyle.italic,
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
                            candidate.leadershipExperience ?? 'No leadership experience information provided.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: candidate.leadershipExperience != null ? null : Colors.grey[600],
                              fontStyle: candidate.leadershipExperience != null ? null : FontStyle.italic,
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
                            candidate.platform ?? 'No platform information provided.',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: candidate.platform != null ? null : Colors.grey[600],
                              fontStyle: candidate.platform != null ? null : FontStyle.italic,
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
                          if (candidate.advocacyPoints != null && candidate.advocacyPoints!.isNotEmpty)
                            ...candidate.advocacyPoints!.asMap().entries.map((entry) => Padding(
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
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ),
                                ],
                              ),
                            ))
                          else
                            Text(
                              'No advocacy points listed.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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

  Widget _buildInfoRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Candidate card with vote results
class CandidateResultCard extends StatelessWidget {
  final Candidate candidate;
  final int totalVotes;
  final int rank;
  final bool isWinner;

  const CandidateResultCard({
    super.key,
    required this.candidate,
    required this.totalVotes,
    required this.rank,
    this.isWinner = false,
  });

  double get percentage =>
      totalVotes > 0 ? (candidate.voteCount / totalVotes) * 100 : 0;
  
  String get rankSuffix {
    if (rank % 10 == 1 && rank != 11) return 'st';
    if (rank % 10 == 2 && rank != 12) return 'nd';
    if (rank % 10 == 3 && rank != 13) return 'rd';
    return 'th';
  }

  @override
  Widget build(BuildContext context) {
    Color rankColor;
    if (rank == 1) {
      rankColor = Colors.amber;
    } else if (rank == 2) {
      rankColor = Colors.grey.shade400;
    } else if (rank == 3) {
      rankColor = Colors.brown.shade300;
    } else {
      rankColor = Colors.blue.shade400;
    }

    return Card(
      elevation: isWinner ? 4 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isWinner ? Colors.amber : Colors.transparent,
          width: 2,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                // Rank badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: rankColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: rankColor.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$rank',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        rankSuffix,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          height: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),

                // Photo
                CircleAvatar(
                  radius: 24,
                  backgroundImage: candidate.photoUrl != null
                      ? NetworkImage(candidate.photoUrl!)
                      : null,
                  child: candidate.photoUrl == null
                      ? Text(candidate.name[0].toUpperCase())
                      : null,
                ),
                const SizedBox(width: 12),

                // Name and vote count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              candidate.name,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                            ),
                          ),
                          // Winner badge
                          if (isWinner)
                            const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${candidate.voteCount} votes (${percentage.toStringAsFixed(1)}%)',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage / 100,
                minHeight: 8,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation(
                  isWinner ? Colors.amber : Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
