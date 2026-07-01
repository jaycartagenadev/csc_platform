import 'package:equatable/equatable.dart';
import '../../domain/entities/document.dart';
import '../../domain/entities/folder.dart';

/// Base class for files state
abstract class FilesState extends Equatable {
  const FilesState();

  @override
  List<Object?> get props => [];
}

/// Initial state
class FilesInitial extends FilesState {
  const FilesInitial();
}

/// Loading state
class FilesLoading extends FilesState {
  const FilesLoading();
}

/// State showing root folders
class RootFoldersLoaded extends FilesState {
  final List<Folder> folders;
  final List<Document> recentDocuments;

  const RootFoldersLoaded({
    required this.folders,
    this.recentDocuments = const [],
  });

  @override
  List<Object?> get props => [folders, recentDocuments];
}

/// State showing folder contents
class FolderContentsLoaded extends FilesState {
  final Folder currentFolder;
  final List<Folder> subfolders;
  final List<Document> documents;
  final List<BreadcrumbItem> breadcrumbs;

  const FolderContentsLoaded({
    required this.currentFolder,
    required this.subfolders,
    required this.documents,
    required this.breadcrumbs,
  });

  @override
  List<Object?> get props => [currentFolder, subfolders, documents, breadcrumbs];
}

/// State showing search results
class SearchResultsLoaded extends FilesState {
  final String query;
  final List<Document> documents;
  final List<BreadcrumbItem> previousBreadcrumbs;
  final Folder? previousFolder;

  const SearchResultsLoaded({
    required this.query,
    required this.documents,
    this.previousBreadcrumbs = const [],
    this.previousFolder,
  });

  bool get isEmpty => documents.isEmpty;

  @override
  List<Object?> get props => [query, documents, previousBreadcrumbs, previousFolder];
}

/// State when searching
class SearchingDocuments extends FilesState {
  final String query;

  const SearchingDocuments(this.query);

  @override
  List<Object?> get props => [query];
}

/// Error state
class FilesError extends FilesState {
  final String message;
  final List<BreadcrumbItem>? breadcrumbs;

  const FilesError({
    required this.message,
    this.breadcrumbs,
  });

  @override
  List<Object?> get props => [message, breadcrumbs];
}

/// State when downloading
class DownloadingDocument extends FilesState {
  final String documentId;
  final String documentName;
  final FilesState previousState;

  const DownloadingDocument({
    required this.documentId,
    required this.documentName,
    required this.previousState,
  });

  @override
  List<Object?> get props => [documentId, documentName, previousState];
}

/// State when download is complete
class DownloadComplete extends FilesState {
  final String documentName;
  final String downloadUrl;
  final FilesState previousState;

  const DownloadComplete({
    required this.documentName,
    required this.downloadUrl,
    required this.previousState,
  });

  @override
  List<Object?> get props => [documentName, downloadUrl, previousState];
}

/// State when download fails
class DownloadFailed extends FilesState {
  final String documentName;
  final String error;
  final FilesState previousState;

  const DownloadFailed({
    required this.documentName,
    required this.error,
    required this.previousState,
  });

  @override
  List<Object?> get props => [documentName, error, previousState];
}

/// Breadcrumb item for navigation
class BreadcrumbItem extends Equatable {
  final String id;
  final String name;

  const BreadcrumbItem({
    required this.id,
    required this.name,
  });

  /// Root breadcrumb
  static const root = BreadcrumbItem(id: '', name: 'Files');

  @override
  List<Object?> get props => [id, name];
}
