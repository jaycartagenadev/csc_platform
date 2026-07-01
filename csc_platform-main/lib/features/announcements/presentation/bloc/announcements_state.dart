import 'package:equatable/equatable.dart';
import '../../domain/entities/announcement.dart';

/// Announcements states
abstract class AnnouncementsState extends Equatable {
  const AnnouncementsState();

  @override
  List<Object?> get props => [];
}

class AnnouncementsInitial extends AnnouncementsState {
  const AnnouncementsInitial();
}

class AnnouncementsLoading extends AnnouncementsState {
  const AnnouncementsLoading();
}

class AnnouncementsLoaded extends AnnouncementsState {
  final List<Announcement> announcements;
  final bool hasReachedMax;
  final int currentPage;

  const AnnouncementsLoaded({
    required this.announcements,
    this.hasReachedMax = false,
    this.currentPage = 1,
  });

  AnnouncementsLoaded copyWith({
    List<Announcement>? announcements,
    bool? hasReachedMax,
    int? currentPage,
  }) {
    return AnnouncementsLoaded(
      announcements: announcements ?? this.announcements,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      currentPage: currentPage ?? this.currentPage,
    );
  }

  @override
  List<Object?> get props => [announcements, hasReachedMax, currentPage];
}

class AnnouncementsError extends AnnouncementsState {
  final String message;

  const AnnouncementsError({required this.message});

  @override
  List<Object?> get props => [message];
}

// Detail states
class AnnouncementDetailLoading extends AnnouncementsState {
  const AnnouncementDetailLoading();
}

class AnnouncementDetailLoaded extends AnnouncementsState {
  final Announcement announcement;

  const AnnouncementDetailLoaded({required this.announcement});

  @override
  List<Object?> get props => [announcement];
}

class AnnouncementDetailError extends AnnouncementsState {
  final String message;

  const AnnouncementDetailError({required this.message});

  @override
  List<Object?> get props => [message];
}
