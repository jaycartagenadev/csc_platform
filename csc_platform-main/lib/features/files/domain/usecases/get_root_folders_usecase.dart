import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/folder.dart';
import '../repositories/file_repository.dart';

/// Use case for getting root folders
class GetRootFoldersUseCase {
  final FileRepository repository;

  GetRootFoldersUseCase(this.repository);

  Future<Either<Failure, List<Folder>>> call() {
    return repository.getRootFolders();
  }
}
