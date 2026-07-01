import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/file_repository.dart';

/// Use case for getting download URL
class GetDownloadUrlUseCase {
  final FileRepository repository;

  GetDownloadUrlUseCase(this.repository);

  Future<Either<Failure, String>> call(String documentId) {
    return repository.getDownloadUrl(documentId);
  }
}
