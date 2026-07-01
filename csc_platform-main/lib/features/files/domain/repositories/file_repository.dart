import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/document.dart';
import '../entities/folder.dart';

/// Repository interface for files and documents
abstract class FileRepository {
  /// Get root folders accessible to user
  Future<Either<Failure, List<Folder>>> getRootFolders();

  /// Get list of documents with pagination and filters
  Future<Either<Failure, List<Document>>> getDocuments({
    required int page,
    required int limit,
    String? folderId,
    String? searchQuery,
  });

  /// Get document by id
  Future<Either<Failure, Document>> getDocumentById(String id);

  /// Get list of folders
  Future<Either<Failure, List<Folder>>> getFolders({
    String? parentId,
  });

  /// Get folder by id
  Future<Either<Failure, Folder>> getFolderById(String id);

  /// Get folder contents (documents and subfolders)
  Future<Either<Failure, FolderContents>> getFolderContents(String folderId);

  /// Search documents
  Future<Either<Failure, List<Document>>> searchDocuments({
    required String query,
    String? folderId,
    required int page,
    required int limit,
  });

  /// Get download URL for a document
  Future<Either<Failure, String>> getDownloadUrl(String documentId);

  /// Get recent documents
  Future<Either<Failure, List<Document>>> getRecentDocuments({
    required int limit,
  });
}

/// Container for folder contents
class FolderContents {
  final Folder folder;
  final List<Folder> subfolders;
  final List<Document> documents;

  const FolderContents({
    required this.folder,
    this.subfolders = const [],
    this.documents = const [],
  });
}
