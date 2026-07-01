import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Page for viewing user's activity history
class ActivityHistoryPage extends StatelessWidget {
  const ActivityHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Activity History'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
              // Handle filter
            },
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'all', child: Text('All Activities')),
              const PopupMenuItem(value: 'events', child: Text('Events')),
              const PopupMenuItem(value: 'elections', child: Text('Elections')),
              const PopupMenuItem(value: 'files', child: Text('Files')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Today section
          _buildDateSection(context, 'Today', [
            _ActivityItem(
              icon: Icons.event_available,
              iconColor: AppColors.success,
              title: 'Checked in to Annual Meeting',
              subtitle: '2 hours ago',
              type: ActivityType.event,
            ),
            _ActivityItem(
              icon: Icons.how_to_vote,
              iconColor: AppColors.primary,
              title: 'Voted in Student Council Election',
              subtitle: '5 hours ago',
              type: ActivityType.election,
            ),
          ]),

          // Yesterday section
          _buildDateSection(context, 'Yesterday', [
            _ActivityItem(
              icon: Icons.download,
              iconColor: AppColors.accent,
              title: 'Downloaded CSC Constitution.pdf',
              subtitle: 'Yesterday at 3:45 PM',
              type: ActivityType.file,
            ),
            _ActivityItem(
              icon: Icons.visibility,
              iconColor: Colors.grey,
              title: 'Viewed Event Guidelines',
              subtitle: 'Yesterday at 2:30 PM',
              type: ActivityType.announcement,
            ),
          ]),

          // This week section
          _buildDateSection(context, 'This Week', [
            _ActivityItem(
              icon: Icons.event,
              iconColor: AppColors.primary,
              title: 'Registered for Campus Cleanup',
              subtitle: 'Dec 28, 2025',
              type: ActivityType.event,
            ),
            _ActivityItem(
              icon: Icons.campaign,
              iconColor: AppColors.primary,
              title: 'Read New Semester Announcement',
              subtitle: 'Dec 27, 2025',
              type: ActivityType.announcement,
            ),
            _ActivityItem(
              icon: Icons.folder,
              iconColor: AppColors.accent,
              title: 'Accessed Meeting Minutes folder',
              subtitle: 'Dec 26, 2025',
              type: ActivityType.file,
            ),
          ]),

          // Earlier section
          _buildDateSection(context, 'Earlier', [
            _ActivityItem(
              icon: Icons.how_to_vote,
              iconColor: AppColors.primary,
              title: 'Voted in Club President Election',
              subtitle: 'Dec 20, 2025',
              type: ActivityType.election,
            ),
            _ActivityItem(
              icon: Icons.event_available,
              iconColor: AppColors.success,
              title: 'Attended Welcome Party',
              subtitle: 'Dec 15, 2025',
              type: ActivityType.event,
            ),
          ]),
        ],
      ),
    );
  }

  Widget _buildDateSection(
    BuildContext context,
    String title,
    List<_ActivityItem> activities,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
        ),
        ...activities.map((activity) => _buildActivityTile(context, activity)),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildActivityTile(BuildContext context, _ActivityItem activity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: activity.iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            activity.icon,
            color: activity.iconColor,
            size: 22,
          ),
        ),
        title: Text(
          activity.title,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          activity.subtitle,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade500,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right,
          color: Colors.grey.shade400,
        ),
      ),
    );
  }
}

enum ActivityType { event, election, announcement, file }

class _ActivityItem {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final ActivityType type;

  const _ActivityItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.type,
  });
}
