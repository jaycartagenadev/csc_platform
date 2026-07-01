import 'package:equatable/equatable.dart';

/// Base class for files events
abstract class FilesEvent extends Equatable {
  const FilesEvent();

  @override
  List<Object?> get props => [];
}

/// Event to load root folders
class LoadRootFolders extends FilesEvent {
  const LoadRootFolders();
}

/// Event to open a folder
class OpenFolder extends FilesEvent {
  final String folderId;
  final String folderName;

  const OpenFolder({
    required this.folderId,
    required this.folderName,
  });

  @override
  List<Object?> get props => [folderId, folderName];
}

/// Event to go back to previous folder
class NavigateBack extends FilesEvent {
  const NavigateBack();
}

/// Event to go to root
class NavigateToRoot extends FilesEvent {
  const NavigateToRoot();
}

/// Event to search documents
class SearchDocuments extends FilesEvent {
  final String query;

  const SearchDocuments(this.query);

  @override
  List<Object?> get props => [query];
}

/// Event to clear search
class ClearSearch extends FilesEvent {
  const ClearSearch();
}

/// Event to download a document
class DownloadDocument extends FilesEvent {
  final String documentId;
  final String documentName;

  const DownloadDocument({
    required this.documentId,
    required this.documentName,
  });

  @override
  List<Object?> get props => [documentId, documentName];
}

/// Event to refresh current folder
class RefreshCurrentFolder extends FilesEvent {
  const RefreshCurrentFolder();
}

/// Event to load recent documents
class LoadRecentDocuments extends FilesEvent {
  const LoadRecentDocuments();
}
