import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/repositories/file_repository.dart';
import 'files_event.dart';
import 'files_state.dart';

/// BLoC for managing files and documents
class FilesBloc extends Bloc<FilesEvent, FilesState> {
  final FileRepository repository;

  // Navigation stack for folder navigation
  List<BreadcrumbItem> _breadcrumbs = [BreadcrumbItem.root];
  String? _currentFolderId;

  FilesBloc({required this.repository}) : super(const FilesInitial()) {
    on<LoadRootFolders>(_onLoadRootFolders);
    on<OpenFolder>(_onOpenFolder);
    on<NavigateBack>(_onNavigateBack);
    on<NavigateToRoot>(_onNavigateToRoot);
    on<SearchDocuments>(_onSearchDocuments);
    on<ClearSearch>(_onClearSearch);
    on<DownloadDocument>(_onDownloadDocument);
    on<RefreshCurrentFolder>(_onRefreshCurrentFolder);
    on<LoadRecentDocuments>(_onLoadRecentDocuments);
  }

  Future<void> _onLoadRootFolders(
    LoadRootFolders event,
    Emitter<FilesState> emit,
  ) async {
    emit(const FilesLoading());
    _breadcrumbs = [BreadcrumbItem.root];
    _currentFolderId = null;

    final foldersResult = await repository.getRootFolders();
    final recentResult = await repository.getRecentDocuments(limit: 5);

    foldersResult.fold(
      (failure) => emit(FilesError(message: failure.message)),
      (folders) {
        final recentDocuments = recentResult.fold(
          (_) => <dynamic>[],
          (docs) => docs,
        );
        emit(RootFoldersLoaded(
          folders: folders,
          recentDocuments: List.from(recentDocuments),
        ));
      },
    );
  }

  Future<void> _onOpenFolder(
    OpenFolder event,
    Emitter<FilesState> emit,
  ) async {
    emit(const FilesLoading());

    _currentFolderId = event.folderId;
    _breadcrumbs.add(BreadcrumbItem(
      id: event.folderId,
      name: event.folderName,
    ));

    final result = await repository.getFolderContents(event.folderId);

    result.fold(
      (failure) {
        _breadcrumbs.removeLast();
        _currentFolderId = _breadcrumbs.length > 1 
            ? _breadcrumbs.last.id 
            : null;
        emit(FilesError(
          message: failure.message,
          breadcrumbs: List.from(_breadcrumbs),
        ));
      },
      (contents) => emit(FolderContentsLoaded(
        currentFolder: contents.folder,
        subfolders: contents.subfolders,
        documents: contents.documents,
        breadcrumbs: List.from(_breadcrumbs),
      )),
    );
  }

  Future<void> _onNavigateBack(
    NavigateBack event,
    Emitter<FilesState> emit,
  ) async {
    if (_breadcrumbs.length <= 1) {
      // Already at root
      return;
    }

    _breadcrumbs.removeLast();
    
    if (_breadcrumbs.length == 1) {
      // Go to root
      add(const LoadRootFolders());
    } else {
      // Go to previous folder
      final previousItem = _breadcrumbs.last;
      _breadcrumbs.removeLast(); // Will be re-added by OpenFolder
      add(OpenFolder(
        folderId: previousItem.id,
        folderName: previousItem.name,
      ));
    }
  }

  Future<void> _onNavigateToRoot(
    NavigateToRoot event,
    Emitter<FilesState> emit,
  ) async {
    add(const LoadRootFolders());
  }

  Future<void> _onSearchDocuments(
    SearchDocuments event,
    Emitter<FilesState> emit,
  ) async {
    if (event.query.trim().isEmpty) {
      add(const ClearSearch());
      return;
    }

    emit(SearchingDocuments(event.query));

    final result = await repository.searchDocuments(
      query: event.query,
      folderId: _currentFolderId,
      page: 1,
      limit: 50,
    );

    result.fold(
      (failure) => emit(FilesError(message: failure.message)),
      (documents) => emit(SearchResultsLoaded(
        query: event.query,
        documents: documents,
        previousBreadcrumbs: List.from(_breadcrumbs),
      )),
    );
  }

  Future<void> _onClearSearch(
    ClearSearch event,
    Emitter<FilesState> emit,
  ) async {
    if (_currentFolderId == null) {
      add(const LoadRootFolders());
    } else {
      add(const RefreshCurrentFolder());
    }
  }

  Future<void> _onDownloadDocument(
    DownloadDocument event,
    Emitter<FilesState> emit,
  ) async {
    final previousState = state;
    
    emit(DownloadingDocument(
      documentId: event.documentId,
      documentName: event.documentName,
      previousState: previousState,
    ));

    final result = await repository.getDownloadUrl(event.documentId);

    result.fold(
      (failure) => emit(DownloadFailed(
        documentName: event.documentName,
        error: failure.message,
        previousState: previousState,
      )),
      (downloadUrl) => emit(DownloadComplete(
        documentName: event.documentName,
        downloadUrl: downloadUrl,
        previousState: previousState,
      )),
    );

    // Restore previous state after a delay
    await Future.delayed(const Duration(seconds: 2));
    emit(previousState);
  }

  Future<void> _onRefreshCurrentFolder(
    RefreshCurrentFolder event,
    Emitter<FilesState> emit,
  ) async {
    if (_currentFolderId == null) {
      add(const LoadRootFolders());
    } else {
      final folderId = _currentFolderId!;
      final folderName = _breadcrumbs.isNotEmpty 
          ? _breadcrumbs.last.name 
          : 'Folder';
      _breadcrumbs.removeLast(); // Will be re-added by OpenFolder
      add(OpenFolder(folderId: folderId, folderName: folderName));
    }
  }

  Future<void> _onLoadRecentDocuments(
    LoadRecentDocuments event,
    Emitter<FilesState> emit,
  ) async {
    final result = await repository.getRecentDocuments(limit: 10);

    final currentState = state;
    if (currentState is RootFoldersLoaded) {
      result.fold(
        (failure) {}, // Ignore errors for recent docs
        (documents) => emit(RootFoldersLoaded(
          folders: currentState.folders,
          recentDocuments: documents,
        )),
      );
    }
  }
}
