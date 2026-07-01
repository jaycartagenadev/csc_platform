import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/document.dart';
import '../repositories/file_repository.dart';

/// Parameters for getting documents
class GetDocumentsParams {
  final int page;
  final int limit;
  final String? folderId;
  final String? searchQuery;

  const GetDocumentsParams({
    required this.page,
    required this.limit,
    this.folderId,
    this.searchQuery,
  });
}

/// Use case for getting documents
class GetDocumentsUseCase {
  final FileRepository repository;

  GetDocumentsUseCase(this.repository);

  Future<Either<Failure, List<Document>>> call(GetDocumentsParams params) {
    return repository.getDocuments(
      page: params.page,
      limit: params.limit,
      folderId: params.folderId,
      searchQuery: params.searchQuery,
    );
  }
}
