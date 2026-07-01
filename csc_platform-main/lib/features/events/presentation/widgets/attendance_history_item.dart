import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/attendance.dart';

/// Widget for displaying attendance history item
class AttendanceHistoryItem extends StatelessWidget {
  final Attendance attendance;
  final String? eventTitle;
  final VoidCallback? onTap;

  const AttendanceHistoryItem({
    super.key,
    required this.attendance,
    this.eventTitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM d, y • h:mm a');

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: _buildStatusIcon(),
        title: Text(
          eventTitle ?? 'Event #${attendance.eventId}',
          style: const TextStyle(fontWeight: FontWeight.w500),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (attendance.checkInTime != null)
              Text(
                'Checked in: ${dateFormat.format(attendance.checkInTime!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (attendance.checkOutTime != null)
              Text(
                'Checked out: ${dateFormat.format(attendance.checkOutTime!)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (attendance.checkInMethod != null)
              Text(
                'Method: ${_formatMethod(attendance.checkInMethod!)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                    ),
              ),
          ],
        ),
        trailing: _buildStatusChip(),
      ),
    );
  }

  Widget _buildStatusIcon() {
    switch (attendance.status) {
      case AttendanceStatus.checkedIn:
        return CircleAvatar(
          backgroundColor: AppColors.success,
          child: const Icon(Icons.check, color: Colors.white),
        );
      case AttendanceStatus.checkedOut:
        return CircleAvatar(
          backgroundColor: AppColors.primary,
          child: const Icon(Icons.logout, color: Colors.white),
        );
      case AttendanceStatus.absent:
        return CircleAvatar(
          backgroundColor: AppColors.error,
          child: const Icon(Icons.close, color: Colors.white),
        );
      case AttendanceStatus.excused:
        return CircleAvatar(
          backgroundColor: AppColors.accent,
          child: const Icon(Icons.info, color: Colors.white),
        );
      default:
        return const CircleAvatar(
          backgroundColor: Colors.grey,
          child: Icon(Icons.schedule, color: Colors.white),
        );
    }
  }

  Widget _buildStatusChip() {
    Color color;
    String text;

    switch (attendance.status) {
      case AttendanceStatus.checkedIn:
        color = AppColors.success;
        text = 'Checked In';
        break;
      case AttendanceStatus.checkedOut:
        color = AppColors.primary;
        text = 'Checked Out';
        break;
      case AttendanceStatus.absent:
        color = AppColors.error;
        text = 'Absent';
        break;
      case AttendanceStatus.excused:
        color = AppColors.accent;
        text = 'Excused';
        break;
      default:
        color = Colors.grey;
        text = 'Registered';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  String _formatMethod(String method) {
    switch (method) {
      case 'qr_code':
        return 'QR Code';
      case 'manual':
        return 'Manual';
      case 'nfc':
        return 'NFC';
      case 'geolocation':
        return 'Location';
      default:
        return method;
    }
  }
}
