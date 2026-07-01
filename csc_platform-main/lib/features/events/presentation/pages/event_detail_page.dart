import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/event.dart';
import '../../domain/entities/event_registration.dart';
import '../../data/models/attendance_model.dart';
import '../bloc/events_bloc.dart';
import '../bloc/events_event.dart';
import '../bloc/events_state.dart';
import 'attendance_check_in_page.dart';

/// Event detail page
class EventDetailPage extends StatefulWidget {
  final String eventId;

  const EventDetailPage({
    super.key,
    required this.eventId,
  });

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  String? _userRole;
  List<AttendanceModel> _attendanceList = [];
  bool _isLoadingAttendance = false;
  bool _showAttendance = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<EventsBloc>().add(EventDetailRequested(eventId: widget.eventId));
      }
    });
    _loadUserRole();
  }

  Future<void> _loadUserRole() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('current_user_id');
      if (userId != null) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .get();
        if (userDoc.exists && mounted) {
          setState(() {
            _userRole = userDoc.data()?['role'] as String? ?? 'student';
          });
          // Load attendance for officers
          if (_isOfficer) {
            _loadEventAttendance();
          }
        }
      }
    } catch (e) {
      debugPrint('Error loading user role: $e');
    }
  }

  Future<void> _loadEventAttendance() async {
    if (_isLoadingAttendance) return;
    
    setState(() {
      _isLoadingAttendance = true;
    });

    try {
      final attendanceSnapshot = await FirebaseFirestore.instance
          .collection('events')
          .doc(widget.eventId)
          .collection('attendance')
          .orderBy('checkedInAt', descending: true)
          .get();

      if (mounted) {
        setState(() {
          _attendanceList = attendanceSnapshot.docs
              .map((doc) => AttendanceModel.fromFirestore(doc))
              .toList();
          _isLoadingAttendance = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading attendance: $e');
      if (mounted) {
        setState(() {
          _isLoadingAttendance = false;
        });
      }
    }
  }

  bool get _isOfficer => _userRole?.toLowerCase() == 'officer' || _userRole?.toLowerCase() == 'admin';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocConsumer<EventsBloc, EventsState>(
        listener: (context, state) {
          if (state is EventRegistrationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('Successfully registered for event!'),
                backgroundColor: AppColors.success,
              ),
            );
            // Refresh event detail
            context.read<EventsBloc>().add(
              EventDetailRequested(eventId: widget.eventId),
            );
          } else if (state is EventRegistrationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is EventDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is EventDetailError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    size: 64,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(height: 16),
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<EventsBloc>().add(
                        EventDetailRequested(eventId: widget.eventId),
                      );
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is EventDetailLoaded) {
            return _buildEventDetail(context, state);
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildEventDetail(BuildContext context, EventDetailLoaded state) {
    final event = state.event;
    final registration = state.registration;
    final dateFormat = DateFormat('EEE, MMM d, y • h:mm a');

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          actions: [
            // Show QR Code button for officers
            if (_isOfficer)
              IconButton(
                onPressed: () => _navigateToQRDisplay(context),
                icon: const Icon(Icons.qr_code),
                tooltip: 'Show QR Code',
              ),
          ],
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              event.title,
              style: const TextStyle(
                shadows: [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 3,
                    color: Colors.black54,
                  ),
                ],
              ),
            ),
            background: event.imageUrl != null
                ? Image.network(
                    event.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.event, size: 64),
                    ),
                  )
                : Container(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.event, size: 64),
                  ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Status chip
                _buildStatusChip(event),
                const SizedBox(height: 16),

                // Date and time
                _buildInfoRow(
                  Icons.calendar_today,
                  'Date & Time',
                  dateFormat.format(event.startDateTime),
                ),
                if (event.endDateTime != event.startDateTime)
                  Padding(
                    padding: const EdgeInsets.only(left: 40),
                    child: Text(
                      'to ${dateFormat.format(event.endDateTime)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ),
                const SizedBox(height: 12),

                // Location
                _buildInfoRow(
                  Icons.location_on,
                  'Location',
                  event.location,
                ),
                if (event.locationDetails != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 40),
                    child: Text(
                      event.locationDetails!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[600],
                          ),
                    ),
                  ),
                const SizedBox(height: 12),

                // Organizer
                _buildInfoRow(
                  Icons.person,
                  'Organizer',
                  event.organizerName,
                ),
                const SizedBox(height: 12),

                // Attendees
                if (event.maxAttendees > 0)
                  _buildInfoRow(
                    Icons.group,
                    'Attendees',
                    '${event.currentAttendees}/${event.maxAttendees}',
                  ),
                const SizedBox(height: 24),

                // Tags
                if (event.tags.isNotEmpty) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: event.tags.map((tag) {
                      return Chip(
                        label: Text(tag),
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceContainerHighest,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                ],

                // Description
                Text(
                  'About this event',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  event.description,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                const SizedBox(height: 32),

                // Registration status
                if (registration != null)
                  _buildRegistrationStatus(context, registration, event),

                // Attendance section for officers
                if (_isOfficer) ...[
                  const SizedBox(height: 24),
                  _buildAttendanceSection(),
                ],

                const SizedBox(height: 100), // Space for FAB
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip(Event event) {
    Color color;
    String text;

    if (event.isOngoing) {
      color = AppColors.eventOngoing;
      text = 'Ongoing';
    } else if (event.isUpcoming) {
      color = AppColors.primary;
      text = 'Upcoming';
    } else {
      color = AppColors.eventCompleted;
      text = 'Past';
    }

    if (event.isFull) {
      color = AppColors.accent;
      text = 'Full';
    }

    return Chip(
      label: Text(
        text,
        style: const TextStyle(color: Colors.white),
      ),
      backgroundColor: color,
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 24, color: Colors.grey[600]),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRegistrationStatus(BuildContext context, EventRegistration registration, Event event) {
    final bool isOngoing = event.status == EventStatus.ongoing;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.success),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'You are registered',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                    Text(
                      'Status: ${registration.status.name}',
                      style: TextStyle(color: AppColors.success),
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Only show attendance buttons for officers when event is ongoing
          if (_isOfficer && isOngoing) ...[
            const SizedBox(height: 16),
            // Row 1: Scan QR and Manual Check-In
            Row(
              children: [
                // Scan QR button (for officers to check in attendees)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToCheckIn(context),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Scan QR'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Manual Check-In button
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _navigateToCheckIn(context),
                    icon: const Icon(Icons.touch_app),
                    label: const Text('Manual'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.secondary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Row 2: Show QR (full width)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _navigateToQRDisplay(context),
                icon: const Icon(Icons.qr_code),
                label: const Text('Show QR Code'),
              ),
            ),
          ] else if (event.status == EventStatus.published) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Attendance will be available when the event starts',
                      style: TextStyle(
                        color: Colors.blue.shade700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else if (event.status == EventStatus.completed) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.event_available, color: Colors.grey.shade600, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This event has ended',
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _navigateToCheckIn(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AttendanceCheckInPage(eventId: widget.eventId),
      ),
    );
  }

  void _navigateToQRDisplay(BuildContext context) {
    // Get event title from bloc state
    final state = context.read<EventsBloc>().state;
    String eventTitle = 'Event';
    if (state is EventDetailLoaded) {
      eventTitle = state.event.title;
    }
    
    context.push(
      Routes.qrDisplay.replaceFirst(':id', widget.eventId) +
      '?title=${Uri.encodeComponent(eventTitle)}',
    );
  }

  Widget _buildAttendanceSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with toggle
          InkWell(
            onTap: () {
              setState(() {
                _showAttendance = !_showAttendance;
              });
              if (_showAttendance && _attendanceList.isEmpty && !_isLoadingAttendance) {
                _loadEventAttendance();
              }
            },
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  Icon(
                    Icons.people_alt,
                    color: AppColors.primary,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Attendance',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${_attendanceList.length} checked in',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _loadEventAttendance,
                    icon: Icon(
                      Icons.refresh,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    tooltip: 'Refresh',
                  ),
                  Icon(
                    _showAttendance 
                        ? Icons.keyboard_arrow_up 
                        : Icons.keyboard_arrow_down,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),

          // Attendance list
          if (_showAttendance) ...[
            const SizedBox(height: 16),
            if (_isLoadingAttendance)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_attendanceList.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.person_off,
                        size: 48,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'No attendance records yet',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _attendanceList.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final attendance = _attendanceList[index];
                  return _buildAttendanceItem(attendance);
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttendanceItem(AttendanceModel attendance) {
    final timeFormat = DateFormat('h:mm a');
    final checkInTime = attendance.checkInTime != null
        ? timeFormat.format(attendance.checkInTime!)
        : 'N/A';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          // Avatar
          CircleAvatar(
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            child: Text(
              attendance.userName.isNotEmpty
                  ? attendance.userName[0].toUpperCase()
                  : '?',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  attendance.userName.isNotEmpty 
                      ? attendance.userName 
                      : attendance.userEmail ?? 'Unknown',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (attendance.idNumber != null && attendance.idNumber!.isNotEmpty) ...[
                      Text(
                        attendance.idNumber!,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (attendance.department != null && attendance.department!.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          attendance.department!,
                          style: TextStyle(
                            fontSize: 10,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          // Time and status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                checkInTime,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (attendance.isLate) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Late',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                  ],
                  Icon(
                    Icons.check_circle,
                    size: 16,
                    color: AppColors.success,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
