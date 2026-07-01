import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/election.dart';
import '../../domain/repositories/election_repository.dart';
import '../bloc/elections_bloc.dart';
import '../bloc/elections_event.dart';
import '../bloc/elections_state.dart';
import '../../../../core/di/injection_container.dart';
import 'election_result_page.dart';

/// Voting page for casting votes in an election
class VotingPage extends StatefulWidget {
  final String electionId;

  const VotingPage({super.key, required this.electionId});

  @override
  State<VotingPage> createState() => _VotingPageState();
}

class _VotingPageState extends State<VotingPage> {
  // Map of position ID to selected candidate ID
  final Map<String, List<String>> _selectedCandidates = {};
  int _currentPositionIndex = 0;
  Map<String, List<String>>? _userVotes; // User's previous votes if already voted
  bool _isLoadingVotes = true;
  Election? _cachedElection; // Cache election to persist during vote submission
  bool _isSubmittingDialogShowing = false; // Track if submitting dialog is showing

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (mounted) {
        context.read<ElectionsBloc>().add(
          ElectionDetailRequested(electionId: widget.electionId),
        );
        // Load user's votes if they've already voted
        await _loadUserVotes();
      }
    });
  }

  Future<void> _loadUserVotes() async {
    print('🔄 Loading user votes for election: ${widget.electionId}');
    try {
      final repository = sl<ElectionRepository>();
      final result = await repository.getUserVotes(widget.electionId);
      result.fold(
        (failure) {
          print('❌ Failed to load user votes: ${failure.message}');
          setState(() {
            _userVotes = null;
            _isLoadingVotes = false;
          });
        },
        (votes) {
          print('✅ User votes loaded: ${votes.length} votes, isEmpty: ${votes.isEmpty}');
          setState(() {
            _userVotes = votes.isNotEmpty ? votes : null;
            _isLoadingVotes = false;
          });
        },
      );
    } catch (e) {
      print('💥 Exception loading user votes: $e');
      setState(() {
        _userVotes = null;
        _isLoadingVotes = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(_userVotes != null ? 'Your Votes' : 'Cast Your Vote'),
        elevation: 0,
      ),
      body: BlocListener<ElectionsBloc, ElectionsState>(
        listenWhen: (previous, current) {
          // Only listen when state actually changes to prevent duplicate dialogs
          print('👂 Listener - Previous: ${previous.runtimeType}, Current: ${current.runtimeType}');
          return previous.runtimeType != current.runtimeType;
        },
        listener: (context, state) {
          print('🔔 Listener triggered - State: ${state.runtimeType}');
          // Handle vote submission states
          if (state is VotesSubmitting) {
            // Show loading dialog
            _isSubmittingDialogShowing = true;
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (dialogContext) => const AlertDialog(
                content: Row(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(width: 16),
                    Text('Submitting your votes...'),
                  ],
                ),
              ),
            ).then((_) {
              _isSubmittingDialogShowing = false;
            });
          } else if (state is VotesSubmittedSuccess) {
            // Close loading dialog if open
            if (_isSubmittingDialogShowing) {
              Navigator.of(context, rootNavigator: true).pop();
              _isSubmittingDialogShowing = false;
            }
            // Show success dialog
            _showSuccessDialogWithVotes(state.election, state.votes);
          } else if (state is VotesSubmitError) {
            // Close loading dialog if open
            if (_isSubmittingDialogShowing) {
              Navigator.of(context, rootNavigator: true).pop();
              _isSubmittingDialogShowing = false;
            }
            // Show error dialog
            _showErrorDialog(state.message);
          } else if (state is ElectionDetailError || state is ElectionsError) {
            // Handle election loading errors
            final message = state is ElectionDetailError 
                ? state.message 
                : (state as ElectionsError).message;
            _showErrorDialog(message);
          }
        },
        child: BlocBuilder<ElectionsBloc, ElectionsState>(
          buildWhen: (previous, current) {
            // Don't rebuild for vote submission states - keep showing the election
            return current is! VotesSubmitting && 
                   current is! VotesSubmittedSuccess && 
                   current is! VotesSubmitError;
          },
          builder: (context, state) {
            print('🔍 VotingPage Builder - State: ${state.runtimeType}, _isLoadingVotes: $_isLoadingVotes, _cachedElection: ${_cachedElection?.id}');
            
            // Show loading only during initial load
            if ((state is ElectionsLoading || state is ElectionDetailLoading || state is ElectionsInitial) && 
                _cachedElection == null && _isLoadingVotes) {
              print('📍 Showing initial loading');
              return const Center(child: CircularProgressIndicator());
            }

            // Cache the election when loaded
            if (state is ElectionDetailLoaded) {
              _cachedElection = state.election;
              print('💾 Cached election: ${state.election.id}');
            }

            // Use cached election or from state
            final election = _cachedElection ?? 
                (state is ElectionDetailLoaded ? state.election : null);

            print('🗳️ Election: ${election?.id}, _isLoadingVotes: $_isLoadingVotes');

            // Still loading votes or election
            if (_isLoadingVotes || election == null) {
              print('⏳ Showing secondary loading - election null: ${election == null}, loading votes: $_isLoadingVotes');
              return const Center(child: CircularProgressIndicator());
            }

            // If election is completed, navigate to results page instead
            if (election.hasEnded) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => BlocProvider.value(
                        value: context.read<ElectionsBloc>(),
                        child: ElectionResultPage(
                          electionId: election.id,
                        ),
                      ),
                    ),
                  );
                }
              });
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

            // If user has already voted, show their votes
            if (_userVotes != null && _userVotes!.isNotEmpty) {
              return _buildVotedView(context, election);
            }
            
            // Otherwise show voting interface
            return _buildVotingContent(context, election);
          },
        ),
      ),
    );
  }

  Widget _buildVotingContent(BuildContext context, Election election) {
    final positions = election.positions;
    final currentPosition = positions[_currentPositionIndex];

    return Column(
      children: [
        // Progress indicator
        LinearProgressIndicator(
          value: (_currentPositionIndex + 1) / positions.length,
          backgroundColor: Colors.grey[200],
        ),

        // Position header
        Container(
          padding: const EdgeInsets.all(20),
          color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
          child: Column(
            children: [
              Text(
                'Position ${_currentPositionIndex + 1} of ${positions.length}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              Text(
                currentPosition.title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (currentPosition.description != null) ...[
                const SizedBox(height: 4),
                Text(
                  currentPosition.description!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),

        // Candidates grid (2 per row)
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: currentPosition.candidates.length,
            itemBuilder: (context, index) {
              final candidate = currentPosition.candidates[index];
              final selections = _selectedCandidates[currentPosition.id] ?? [];
              final isSelected = selections.contains(candidate.id);

              return Card(
                elevation: isSelected ? 4 : 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: isSelected
                      ? BorderSide(
                          color: Theme.of(context).colorScheme.primary,
                          width: 2,
                        )
                      : BorderSide.none,
                ),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      final selections = _selectedCandidates[currentPosition.id] ?? [];
                      if (selections.contains(candidate.id)) {
                        // Deselect
                        selections.remove(candidate.id);
                        if (selections.isEmpty) {
                          _selectedCandidates.remove(currentPosition.id);
                        }
                      } else {
                        // Select (respecting maxVotes)
                        if (selections.length < currentPosition.maxVotes) {
                          final newSelections = List<String>.from(selections)..add(candidate.id);
                          _selectedCandidates[currentPosition.id] = newSelections;
                        } else if (currentPosition.maxVotes == 1) {
                          // Replace selection for single-choice positions
                          _selectedCandidates[currentPosition.id] = [candidate.id];
                        }
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Selection indicator at top right
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (isSelected)
                              Icon(
                                Icons.check_circle,
                                color: Theme.of(context).colorScheme.primary,
                                size: 24,
                              )
                            else
                              Icon(
                                Icons.circle_outlined,
                                color: Colors.grey[400],
                                size: 24,
                              ),
                          ],
                        ),

                        // Candidate photo
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                          backgroundImage: candidate.photoUrl != null
                              ? NetworkImage(candidate.photoUrl!)
                              : null,
                          child: candidate.photoUrl == null
                              ? Text(
                                  candidate.name[0].toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  ),
                                )
                              : null,
                        ),
                        
                        const SizedBox(height: 8),

                        // Candidate name
                        Text(
                          candidate.name,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        
                        // Position label
                        if (candidate.bio != null)
                          Text(
                            candidate.bio!,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                              fontSize: 11,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),

                        const SizedBox(height: 8),

                        // See Credentials button
                        OutlinedButton(
                          onPressed: () => _showCandidateCredentials(context, candidate),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            minimumSize: const Size(0, 32),
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            'See Credentials',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Navigation buttons
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Row(
            children: [
              if (_currentPositionIndex > 0)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _currentPositionIndex--;
                      });
                    },
                    child: const Text('Previous'),
                  ),
                ),
              if (_currentPositionIndex > 0) const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: (_selectedCandidates[currentPosition.id]?.isNotEmpty ?? false)
                      ? () {
                          if (_currentPositionIndex < positions.length - 1) {
                            setState(() {
                              _currentPositionIndex++;
                            });
                          } else {
                            _showConfirmationDialog(context, election);
                          }
                        }
                      : null,
                  child: Text(
                    _currentPositionIndex < positions.length - 1
                        ? 'Next'
                        : 'Review & Submit',
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showConfirmationDialog(BuildContext context, Election election) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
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
              const SizedBox(height: 20),

              Text(
                'Review Your Votes',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Please review your selections before submitting',
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),

              // Vote summary
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: election.positions.length,
                  itemBuilder: (context, index) {
                    final position = election.positions[index];
                    final selectedCandidateIds =
                        _selectedCandidates[position.id] ?? [];
                    final selectedCandidates = selectedCandidateIds.isNotEmpty
                        ? position.candidates.where(
                            (c) => selectedCandidateIds.contains(c.id),
                          ).toList()
                        : <Candidate>[];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Position header
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.primary.withValues(alpha: 0.1),
                                  child: Text(
                                    '${index + 1}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    position.title,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (selectedCandidates.isNotEmpty)
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 20),
                                    onPressed: () {
                                      Navigator.pop(context);
                                      setState(() {
                                        _currentPositionIndex = index;
                                      });
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Divider(height: 1),
                            const SizedBox(height: 8),
                            
                            // Selected candidates
                            if (selectedCandidates.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'No selection',
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              )
                            else
                              ...selectedCandidates.map((candidate) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    // Candidate avatar
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: Theme.of(context)
                                          .colorScheme
                                          .primary
                                          .withValues(alpha: 0.1),
                                      backgroundImage: candidate.photoUrl != null
                                          ? NetworkImage(candidate.photoUrl!)
                                          : null,
                                      child: candidate.photoUrl == null
                                          ? Text(
                                              candidate.name[0].toUpperCase(),
                                              style: TextStyle(
                                                fontSize: 16,
                                                color: Theme.of(context).colorScheme.primary,
                                              ),
                                            )
                                          : null,
                                    ),
                                    const SizedBox(width: 12),
                                    
                                    // Candidate name
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            candidate.name,
                                            style: TextStyle(
                                              color: Theme.of(context).colorScheme.primary,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          if (candidate.bio != null)
                                            Text(
                                              candidate.bio!,
                                              style: Theme.of(context).textTheme.bodySmall,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                        ],
                                      ),
                                    ),
                                    
                                    // View credentials button
                                    TextButton.icon(
                                      onPressed: () => _showCandidateCredentials(context, candidate),
                                      icon: const Icon(Icons.info_outline, size: 16),
                                      label: const Text('View', style: TextStyle(fontSize: 12)),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        minimumSize: const Size(0, 32),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              // Warning
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber, color: Colors.orange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Once submitted, your vote cannot be changed.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.orange[800],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Submit button
              ElevatedButton(
                onPressed: () => _submitVotes(context, election),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.green,
                ),
                child: const Text(
                  'Submit Votes',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submitVotes(BuildContext bottomSheetContext, Election election) {
    // Capture the bloc before popping
    final electionsBloc = context.read<ElectionsBloc>();

    Navigator.pop(bottomSheetContext); // Close bottom sheet

    // Submit votes via bloc - the BlocListener will handle loading/success/error states
    electionsBloc.add(
      VotesSubmitted(
        electionId: widget.electionId,
        votes: _selectedCandidates,
        election: election,
      ),
    );
  }

  void _showSuccessDialogWithVotes(Election election, Map<String, List<String>> votes) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle, color: Colors.green, size: 64),
        title: const Text('Vote Submitted!'),
        content: const Text(
          'Thank you for participating in the election. Your vote has been recorded successfully.',
          textAlign: TextAlign.center,
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(); // Close dialog
              Navigator.of(context).pop(); // Go back to elections
            },
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.error_outline, color: Colors.red, size: 64),
        title: const Text('Submission Failed'),
        content: Text(
          message,
          textAlign: TextAlign.center,
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop(); // Close dialog
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showCandidateCredentials(BuildContext context, Candidate candidate) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    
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
                                  color: primaryColor,
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: primaryColor.withValues(alpha: 0.3),
                                    blurRadius: 12,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 55,
                                backgroundColor: primaryColor.withValues(alpha: 0.1),
                                backgroundImage: candidate.photoUrl != null
                                    ? NetworkImage(candidate.photoUrl!)
                                    : null,
                                child: candidate.photoUrl == null
                                    ? Text(
                                        candidate.name[0].toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 44,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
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
                                  color: primaryColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  candidate.bio!,
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: primaryColor,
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
                                      color: primaryColor,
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
                  backgroundColor: primaryColor,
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
    final primaryColor = Theme.of(context).colorScheme.primary;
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
              Icon(icon, size: 20, color: primaryColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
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

  Widget _buildVotedView(BuildContext context, Election election) {
    return Column(
      children: [
        // Info banner
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.green.shade50,
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade700, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You have already voted',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Here are the candidates you voted for:',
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

        // List of voted candidates
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: election.positions.length,
            itemBuilder: (context, index) {
              final position = election.positions[index];
              final votedCandidateIds = _userVotes![position.id] ?? [];
              
              if (votedCandidateIds.isEmpty) {
                return const SizedBox.shrink();
              }

              final candidates = position.candidates.where(
                (c) => votedCandidateIds.contains(c.id),
              ).toList();

              if (candidates.isEmpty) {
                return const SizedBox.shrink();
              }

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Position title
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              position.title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),

                      // Candidate(s) info
                      ...candidates.map((candidate) => Padding(
                        padding: EdgeInsets.only(bottom: candidates.length > 1 ? 16.0 : 0),
                        child: Row(
                          children: [
                            // Candidate photo
                            CircleAvatar(
                              radius: 30,
                              backgroundColor: Theme.of(context)
                                  .colorScheme
                                  .primary
                                  .withValues(alpha: 0.1),
                              backgroundImage: candidate.photoUrl != null
                                  ? NetworkImage(candidate.photoUrl!)
                                  : null,
                              child: candidate.photoUrl == null
                                  ? Text(
                                      candidate.name.isNotEmpty
                                          ? candidate.name[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 16),

                            // Candidate details
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    candidate.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                  if (candidate.bio != null) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      candidate.bio!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: Colors.grey.shade600,
                                          ),
                                    ),
                                  ],
                                  if (candidate.platform != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      candidate.platform!,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ),

                            // Check icon
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.check,
                                color: Colors.green.shade700,
                              ),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Bottom button
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: const Text('Back to Elections'),
            ),
          ),
        ),
      ],
    );
  }
}
