import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_announcements_usecase.dart';
import '../../domain/usecases/get_announcement_detail_usecase.dart';
import 'announcements_event.dart';
import 'announcements_state.dart';

class AnnouncementsBloc extends Bloc<AnnouncementsEvent, AnnouncementsState> {
  final GetAnnouncementsUseCase getAnnouncementsUseCase;
  final GetAnnouncementDetailUseCase getAnnouncementDetailUseCase;

  static const int _pageSize = 20;

  AnnouncementsBloc({
    required this.getAnnouncementsUseCase,
    required this.getAnnouncementDetailUseCase,
  }) : super(const AnnouncementsInitial()) {
    on<AnnouncementsFetchRequested>(_onFetchRequested);
    on<AnnouncementsLoadMore>(_onLoadMore);
    on<AnnouncementsSearchRequested>(_onSearchRequested);
    on<AnnouncementDetailRequested>(_onDetailRequested);
  }

  Future<void> _onFetchRequested(
    AnnouncementsFetchRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    emit(const AnnouncementsLoading());

    final result = await getAnnouncementsUseCase(
      const GetAnnouncementsParams(page: 1, limit: _pageSize),
    );

    result.fold(
      (failure) => emit(AnnouncementsError(message: failure.message)),
      (announcements) => emit(AnnouncementsLoaded(
        announcements: announcements,
        hasReachedMax: announcements.length < _pageSize,
        currentPage: 1,
      )),
    );
  }

  Future<void> _onLoadMore(
    AnnouncementsLoadMore event,
    Emitter<AnnouncementsState> emit,
  ) async {
    final currentState = state;
    if (currentState is! AnnouncementsLoaded || currentState.hasReachedMax) {
      return;
    }

    final nextPage = currentState.currentPage + 1;
    final result = await getAnnouncementsUseCase(
      GetAnnouncementsParams(page: nextPage, limit: _pageSize),
    );

    result.fold(
      (failure) => emit(AnnouncementsError(message: failure.message)),
      (announcements) => emit(currentState.copyWith(
        announcements: [...currentState.announcements, ...announcements],
        hasReachedMax: announcements.length < _pageSize,
        currentPage: nextPage,
      )),
    );
  }

  Future<void> _onSearchRequested(
    AnnouncementsSearchRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    emit(const AnnouncementsLoading());

    final result = await getAnnouncementsUseCase(
      GetAnnouncementsParams(
        page: 1,
        limit: _pageSize,
        searchQuery: event.query.isEmpty ? null : event.query,
      ),
    );

    result.fold(
      (failure) => emit(AnnouncementsError(message: failure.message)),
      (announcements) => emit(AnnouncementsLoaded(
        announcements: announcements,
        hasReachedMax: announcements.length < _pageSize,
        currentPage: 1,
      )),
    );
  }

  Future<void> _onDetailRequested(
    AnnouncementDetailRequested event,
    Emitter<AnnouncementsState> emit,
  ) async {
    emit(const AnnouncementDetailLoading());

    final result = await getAnnouncementDetailUseCase(event.id);

    result.fold(
      (failure) => emit(AnnouncementDetailError(message: failure.message)),
      (announcement) => emit(AnnouncementDetailLoaded(announcement: announcement)),
    );
  }
}
