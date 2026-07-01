import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../bloc/events_bloc.dart';
import '../bloc/events_event.dart';
import '../bloc/events_state.dart';
import '../widgets/event_card.dart';
import '../widgets/events_search_bar.dart';

/// Events list page
class EventsPage extends StatefulWidget {
  const EventsPage({super.key});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    // Trigger initial fetch after the widget is mounted
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<EventsBloc>().add(const EventsFetchRequested());
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<EventsBloc>().add(const EventsLoadMore());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll * 0.9);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Events'),
        actions: [
          BlocBuilder<EventsBloc, EventsState>(
            builder: (context, state) {
              final hasFilter = state is EventsLoaded && state.statusFilter != null;
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.filter_list),
                    onPressed: () => _showFilterDialog(context),
                  ),
                  if (hasFilter)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          EventsSearchBar(
            onSearch: (query) {
              context.read<EventsBloc>().add(
                EventsSearchRequested(query: query),
              );
            },
          ),
          // Filter chips
          BlocBuilder<EventsBloc, EventsState>(
            builder: (context, state) {
              if (state is EventsLoaded && state.statusFilter != null) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Text(
                        'Filter: ',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 14,
                        ),
                      ),
                      Chip(
                        label: Text(_getFilterLabel(state.statusFilter!)),
                        deleteIcon: const Icon(Icons.close, size: 18),
                        onDeleted: () {
                          context.read<EventsBloc>().add(
                            const EventsFilterByStatus(status: null),
                          );
                        },
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        labelStyle: TextStyle(color: AppColors.primary),
                        deleteIconColor: AppColors.primary,
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          Expanded(
            child: BlocBuilder<EventsBloc, EventsState>(
              builder: (context, state) {
                if (state is EventsLoading) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (state is EventsError) {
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
                            'Failed to load events',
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
                              context.read<EventsBloc>().add(
                                const EventsFetchRequested(),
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

                if (state is EventsLoaded) {
                  if (state.events.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: AppColors.accent.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.event_busy_rounded,
                                size: 56,
                                color: AppColors.accent,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'No Events Found',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Check back later for upcoming events',
                              style: TextStyle(color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return RefreshIndicator(
                    onRefresh: () async {
                      context.read<EventsBloc>().add(
                        const EventsFetchRequested(),
                      );
                    },
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: state.hasReachedMax
                          ? state.events.length
                          : state.events.length + 1,
                      itemBuilder: (context, index) {
                        if (index >= state.events.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final event = state.events[index];
                        
                        // Get user info for QR code feature
                        final authState = context.read<AuthBloc>().state;
                        final isStudent = authState is AuthAuthenticated && 
                            authState.user.isStudent;
                        final isOfficer = authState is AuthAuthenticated && 
                            authState.user.isOfficer;
                        final idNumber = authState is AuthAuthenticated 
                            ? authState.user.idNumber 
                            : null;
                        final studentName = authState is AuthAuthenticated 
                            ? authState.user.fullName 
                            : null;
                        final department = authState is AuthAuthenticated 
                            ? authState.user.department 
                            : null;

                        return EventCard(
                          event: event,
                          onTap: () => _navigateToDetail(context, event.id),
                          isStudent: isStudent,
                          isOfficer: isOfficer,
                          studentId: idNumber,
                          studentName: studentName,
                          department: department,
                        );
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToDetail(BuildContext context, String eventId) {
    context.push('/events/$eventId');
  }

  String _getFilterLabel(String status) {
    switch (status) {
      case 'upcoming':
        return 'Upcoming';
      case 'ongoing':
        return 'Ongoing';
      case 'past':
        return 'Past';
      default:
        return 'All';
    }
  }

  void _showFilterDialog(BuildContext context) {
    // Get current filter from bloc state
    final currentState = context.read<EventsBloc>().state;
    String? currentFilter;
    if (currentState is EventsLoaded) {
      currentFilter = currentState.statusFilter;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (dialogContext) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Filter Events',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            _buildFilterOption(
              context,
              icon: Icons.calendar_today_rounded,
              title: 'All Events',
              color: AppColors.primary,
              isSelected: currentFilter == null,
              onTap: () {
                Navigator.pop(dialogContext);
                context.read<EventsBloc>().add(
                  const EventsFilterByStatus(status: null),
                );
              },
            ),
            _buildFilterOption(
              context,
              icon: Icons.upcoming_rounded,
              title: 'Upcoming',
              color: AppColors.accent,
              isSelected: currentFilter == 'upcoming',
              onTap: () {
                Navigator.pop(dialogContext);
                context.read<EventsBloc>().add(
                  const EventsFilterByStatus(status: 'upcoming'),
                );
              },
            ),
            _buildFilterOption(
              context,
              icon: Icons.play_circle_rounded,
              title: 'Ongoing',
              color: AppColors.success,
              isSelected: currentFilter == 'ongoing',
              onTap: () {
                Navigator.pop(dialogContext);
                context.read<EventsBloc>().add(
                  const EventsFilterByStatus(status: 'ongoing'),
                );
              },
            ),
            _buildFilterOption(
              context,
              icon: Icons.history_rounded,
              title: 'Past',
              color: Colors.grey,
              isSelected: currentFilter == 'past',
              onTap: () {
                Navigator.pop(dialogContext);
                context.read<EventsBloc>().add(
                  const EventsFilterByStatus(status: 'past'),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isSelected 
            ? color.withValues(alpha: 0.15)
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: isSelected 
            ? Border.all(color: color, width: 2)
            : null,
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: color.withValues(alpha: 0.9),
          ),
        ),
        trailing: isSelected 
            ? Icon(Icons.check_circle, color: color)
            : Icon(Icons.chevron_right_rounded, color: color.withValues(alpha: 0.5)),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
