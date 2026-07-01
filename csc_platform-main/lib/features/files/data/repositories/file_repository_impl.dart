import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/document.dart';
import '../../domain/entities/folder.dart';
import '../../domain/repositories/file_repository.dart';
import '../datasources/file_remote_datasource.dart';
import '../datasources/file_local_datasource.dart';

/// Implementation of FileRepository
class FileRepositoryImpl implements FileRepository {
  final FileRemoteDataSource remoteDataSource;
  final FileLocalDataSource localDataSource;

  FileRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<Folder>>> getRootFolders() async {
    try {
      // Try cache first
      final cached = await localDataSource.getCachedRootFolders();
      if (cached != null) {
        // Return cached data immediately, then refresh in background
        _refreshRootFolders();
        return Right(cached);
      }

      // Fetch from remote
      final folders = await remoteDataSource.getRootFolders();
      await localDataSource.cacheRootFolders(folders);
      return Right(folders);
    } catch (e) {
      // Try cache on error
      final cached = await localDataSource.getCachedRootFolders();
      if (cached != null) {
        return Right(cached);
      }
      return Left(ServerFailure(message: 'Failed to load folders: $e'));
    }
  }

  Future<void> _refreshRootFolders() async {
    try {
      final folders = await remoteDataSource.getRootFolders();
      await localDataSource.cacheRootFolders(folders);
    } catch (_) {
      // Ignore refresh errors
    }
  }

  @override
  Future<Either<Failure, FolderContents>> getFolderContents(String folderId) async {
    try {
      // Try cache first
      final cached = await localDataSource.getCachedFolderContents(folderId);
      if (cached != null && !cached.isStale) {
        return Right(FolderContents(
          folder: cached.folder,
          subfolders: cached.subfolders,
          documents: cached.documents,
        ));
      }

      // Fetch from remote
      final response = await remoteDataSource.getFolderContents(folderId);
      
      await localDataSource.cacheFolderContents(
        folderId,
        response.folder,
        response.subfolders,
        response.documents,
      );

      return Right(FolderContents(
        folder: response.folder,
        subfolders: response.subfolders,
        documents: response.documents,
      ));
    } catch (e) {
      // Try cache on error
      final cached = await localDataSource.getCachedFolderContents(folderId);
      if (cached != null) {
        return Right(FolderContents(
          folder: cached.folder,
          subfolders: cached.subfolders,
          documents: cached.documents,
        ));
      }
      return Left(ServerFailure(message: 'Failed to load folder contents: $e'));
    }
  }

  @override
  Future<Either<Failure, Document>> getDocumentById(String id) async {
    try {
      // Try cache first
      final cached = await localDataSource.getCachedDocument(id);
      if (cached != null) {
        return Right(cached);
      }

      // Fetch from remote
      final document = await remoteDataSource.getDocumentById(id);
      await localDataSource.cacheDocument(document);
      return Right(document);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to load document: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Document>>> searchDocuments({
    required String query,
    String? folderId,
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final documents = await remoteDataSource.searchDocuments(
        query: query,
        folderId: folderId,
        page: page,
        limit: limit,
      );
      return Right(documents);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to search documents: $e'));
    }
  }

  @override
  Future<Either<Failure, String>> getDownloadUrl(String documentId) async {
    try {
      // Track access for recent history
      await localDataSource.trackDocumentAccess(documentId);
      
      final downloadUrl = await remoteDataSource.getDownloadUrl(documentId);
      return Right(downloadUrl);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to get download URL: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Document>>> getDocuments({
    required int page,
    required int limit,
    String? folderId,
    String? searchQuery,
  }) async {
    try {
      if (searchQuery != null && searchQuery.isNotEmpty) {
        final documents = await remoteDataSource.searchDocuments(
          query: searchQuery,
          folderId: folderId,
          page: page,
          limit: limit,
        );
        return Right(documents);
      }
      
      if (folderId != null) {
        final response = await remoteDataSource.getFolderContents(folderId);
        return Right(response.documents);
      }
      
      return const Right([]);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to load documents: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Folder>>> getFolders({String? parentId}) async {
    try {
      if (parentId == null) {
        return getRootFolders();
      }
      
      final response = await remoteDataSource.getFolderContents(parentId);
      return Right(response.subfolders);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to load folders: $e'));
    }
  }

  @override
  Future<Either<Failure, Folder>> getFolderById(String id) async {
    try {
      final response = await remoteDataSource.getFolderContents(id);
      return Right(response.folder);
    } catch (e) {
      return Left(ServerFailure(message: 'Failed to load folder: $e'));
    }
  }

  @override
  Future<Either<Failure, List<Document>>> getRecentDocuments({
    int limit = 10,
  }) async {
    try {
      // Try cache first
      final cached = await localDataSource.getCachedRecentDocuments();
      if (cached != null) {
        _refreshRecentDocuments(limit);
        return Right(cached);
      }

      // Fetch from remote
      final documents = await remoteDataSource.getRecentDocuments(limit: limit);
      await localDataSource.cacheRecentDocuments(documents);
      return Right(documents);
    } catch (e) {
      final cached = await localDataSource.getCachedRecentDocuments();
      if (cached != null) {
        return Right(cached);
      }
      return Left(ServerFailure(message: 'Failed to load recent documents: $e'));
    }
  }

  Future<void> _refreshRecentDocuments(int limit) async {
    try {
      final documents = await remoteDataSource.getRecentDocuments(limit: limit);
      await localDataSource.cacheRecentDocuments(documents);
    } catch (_) {
      // Ignore refresh errors
    }
  }
}
