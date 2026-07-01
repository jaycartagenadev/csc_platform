import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// Page for managing notification settings
class NotificationsSettingsPage extends StatefulWidget {
  const NotificationsSettingsPage({super.key});

  @override
  State<NotificationsSettingsPage> createState() => _NotificationsSettingsPageState();
}

class _NotificationsSettingsPageState extends State<NotificationsSettingsPage> {
  // Notification settings
  bool _pushEnabled = true;
  bool _emailEnabled = true;
  bool _announcementNotifs = true;
  bool _eventNotifs = true;
  bool _electionNotifs = true;
  bool _reminderNotifs = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Notifications'),
      ),
      body: ListView(
        children: [
          // General section
          _buildSectionHeader('General'),
          _buildSwitchTile(
            icon: Icons.notifications_active_outlined,
            title: 'Push Notifications',
            subtitle: 'Receive push notifications on your device',
            value: _pushEnabled,
            onChanged: (value) => setState(() => _pushEnabled = value),
          ),
          _buildSwitchTile(
            icon: Icons.email_outlined,
            title: 'Email Notifications',
            subtitle: 'Receive notifications via email',
            value: _emailEnabled,
            onChanged: (value) => setState(() => _emailEnabled = value),
          ),

          const Divider(height: 32),

          // Categories section
          _buildSectionHeader('Categories'),
          _buildSwitchTile(
            icon: Icons.campaign_outlined,
            title: 'Announcements',
            subtitle: 'New announcements from CSC',
            value: _announcementNotifs,
            onChanged: _pushEnabled
                ? (value) => setState(() => _announcementNotifs = value)
                : null,
          ),
          _buildSwitchTile(
            icon: Icons.event_outlined,
            title: 'Events',
            subtitle: 'Event updates and reminders',
            value: _eventNotifs,
            onChanged: _pushEnabled
                ? (value) => setState(() => _eventNotifs = value)
                : null,
          ),
          _buildSwitchTile(
            icon: Icons.how_to_vote_outlined,
            title: 'Elections',
            subtitle: 'Voting reminders and results',
            value: _electionNotifs,
            onChanged: _pushEnabled
                ? (value) => setState(() => _electionNotifs = value)
                : null,
          ),
          _buildSwitchTile(
            icon: Icons.alarm_outlined,
            title: 'Reminders',
            subtitle: 'Personal reminders and deadlines',
            value: _reminderNotifs,
            onChanged: _pushEnabled
                ? (value) => setState(() => _reminderNotifs = value)
                : null,
          ),

          const Divider(height: 32),

          // Quiet hours section
          _buildSectionHeader('Quiet Hours'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.nightlight_outlined,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Do Not Disturb',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        '10:00 PM - 7:00 AM',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => _showQuietHoursDialog(context),
                  child: const Text('Edit'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required void Function(bool)? onChanged,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: (onChanged != null ? AppColors.primary : Colors.grey).withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          icon,
          color: onChanged != null ? AppColors.primary : Colors.grey,
          size: 22,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: onChanged != null ? null : Colors.grey,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey.shade500,
        ),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: AppColors.primary,
      ),
    );
  }

  void _showQuietHoursDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Quiet Hours'),
        content: const Text('Configure your Do Not Disturb schedule. Notifications will be silenced during these hours.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
