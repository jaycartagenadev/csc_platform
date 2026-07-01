import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/document.dart';
import '../repositories/file_repository.dart';

/// Parameters for searching documents
class SearchDocumentsParams {
  final String query;
  final String? folderId;
  final int page;
  final int limit;

  const SearchDocumentsParams({
    required this.query,
    this.folderId,
    this.page = 1,
    this.limit = 20,
  });
}

/// Use case for searching documents
class SearchDocumentsUseCase {
  final FileRepository repository;

  SearchDocumentsUseCase(this.repository);

  Future<Either<Failure, List<Document>>> call(SearchDocumentsParams params) {
    return repository.searchDocuments(
      query: params.query,
      folderId: params.folderId,
      page: params.page,
      limit: params.limit,
    );
  }
}
