import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/election.dart';
import '../repositories/election_repository.dart';

/// Parameters for getting elections
class GetElectionsParams {
  final int page;
  final int limit;
  final ElectionStatus? status;
  final bool forceRefresh;

  const GetElectionsParams({
    required this.page,
    required this.limit,
    this.status,
    this.forceRefresh = false,
  });
}

/// Use case for getting elections
class GetElectionsUseCase {
  final ElectionRepository repository;

  GetElectionsUseCase(this.repository);

  Future<Either<Failure, List<Election>>> call(GetElectionsParams params) {
    return repository.getElections(
      page: params.page,
      limit: params.limit,
      status: params.status,
      forceRefresh: params.forceRefresh,
    );
  }
}
