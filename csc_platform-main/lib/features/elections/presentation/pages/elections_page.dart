import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/elections_bloc.dart';
import '../bloc/elections_event.dart';
import '../bloc/elections_state.dart';
import '../widgets/election_card.dart';

/// Elections list page
class ElectionsPage extends StatefulWidget {
  const ElectionsPage({super.key});

  @override
  State<ElectionsPage> createState() => _ElectionsPageState();
}

class _ElectionsPageState extends State<ElectionsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    // Trigger initial fetch after the widget is mounted
    _fetchElectionsForCurrentTab();
  }

  void _fetchElectionsForCurrentTab() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      String status;
      switch (_tabController.index) {
        case 1:
          status = 'upcoming';
          break;
        case 2:
          status = 'completed';
          break;
        default:
          status = 'active';
      }
      context.read<ElectionsBloc>().add(ElectionsFetchRequested(status: status));
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      String? status;
      switch (_tabController.index) {
        case 0:
          status = 'active';
          break;
        case 1:
          status = 'upcoming';
          break;
        case 2:
          status = 'completed';
          break;
      }
      context.read<ElectionsBloc>().add(ElectionsFetchRequested(status: status));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Elections'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Active'),
            Tab(text: 'Upcoming'),
            Tab(text: 'Completed'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildElectionsList(),
          _buildElectionsList(),
          _buildElectionsList(),
        ],
      ),
    );
  }

  Widget _buildElectionsList() {
    return BlocBuilder<ElectionsBloc, ElectionsState>(
      builder: (context, state) {
        if (state is ElectionsLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state is ElectionsError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.error_outline_rounded,
                      size: 56,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Failed to load elections',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () {
                      context.read<ElectionsBloc>().add(
                            const ElectionsFetchRequested(status: 'active'),
                          );
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try Again'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is ElectionsLoaded) {
          if (state.elections.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async {
                final completer = Completer<void>();
                context.read<ElectionsBloc>().add(
                      ElectionsRefreshRequested(
                        status: state.statusFilter,
                        completer: completer,
                      ),
                    );
                return completer.future;
              },
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.08),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.how_to_vote_outlined,
                                  size: 56,
                                  color: AppColors.primary.withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(height: 24),
                              Text(
                                'No Elections Found',
                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Check back later for upcoming elections',
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Pull down to refresh',
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              final completer = Completer<void>();
              context.read<ElectionsBloc>().add(
                    ElectionsRefreshRequested(
                      status: state.statusFilter,
                      completer: completer,
                    ),
                  );
              return completer.future;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.elections.length,
              itemBuilder: (context, index) {
                final election = state.elections[index];
                return ElectionCard(
                  election: election,
                  onTap: () => _navigateToDetail(context, election.id),
                );
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Future<void> _navigateToDetail(BuildContext context, String electionId) async {
    // Capture the bloc reference BEFORE navigation to avoid context issues
    final bloc = context.read<ElectionsBloc>();
    await context.push('/elections/$electionId');
    // When returning from detail page, restore the cached elections list
    if (mounted) {
      bloc.add(const ElectionsListRestoreRequested());
    }
  }
}
