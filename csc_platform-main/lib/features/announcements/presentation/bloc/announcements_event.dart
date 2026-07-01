import 'package:equatable/equatable.dart';

/// Announcements events
abstract class AnnouncementsEvent extends Equatable {
  const AnnouncementsEvent();

  @override
  List<Object?> get props => [];
}

class AnnouncementsFetchRequested extends AnnouncementsEvent {
  final bool refresh;

  const AnnouncementsFetchRequested({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

class AnnouncementsLoadMore extends AnnouncementsEvent {
  const AnnouncementsLoadMore();
}

class AnnouncementsSearchRequested extends AnnouncementsEvent {
  final String query;

  const AnnouncementsSearchRequested({required this.query});

  @override
  List<Object?> get props => [query];
}

class AnnouncementDetailRequested extends AnnouncementsEvent {
  final String id;

  const AnnouncementDetailRequested({required this.id});

  @override
  List<Object?> get props => [id];
}
