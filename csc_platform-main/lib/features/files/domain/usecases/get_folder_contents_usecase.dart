import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../repositories/file_repository.dart';

/// Use case for getting folder contents
class GetFolderContentsUseCase {
  final FileRepository repository;

  GetFolderContentsUseCase(this.repository);

  Future<Either<Failure, FolderContents>> call(String folderId) {
    return repository.getFolderContents(folderId);
  }
}
