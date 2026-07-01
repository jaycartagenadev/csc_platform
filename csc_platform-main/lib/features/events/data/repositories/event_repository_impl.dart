import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/event.dart';
import '../../domain/entities/event_registration.dart';
import '../../domain/repositories/event_repository.dart';
import '../datasources/event_remote_datasource.dart';
import '../datasources/event_local_datasource.dart';

/// Implementation of EventRepository
class EventRepositoryImpl implements EventRepository {
  final EventRemoteDataSource remoteDataSource;
  final EventLocalDataSource localDataSource;

  EventRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, List<Event>>> getEvents({
    required int page,
    required int limit,
    String? searchQuery,
    EventStatus? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final events = await remoteDataSource.getEvents(
        page: page,
        limit: limit,
        searchQuery: searchQuery,
        status: status,
        startDate: startDate,
        endDate: endDate,
      );
      
      // Cache events for offline access
      if (page == 1) {
        await localDataSource.cacheEvents(events);
      }
      
      return Right(events);
    } on Exception catch (e) {
      // Try to get cached events on network failure
      try {
        final cachedEvents = await localDataSource.getCachedEvents();
        if (cachedEvents.isNotEmpty) {
          return Right(cachedEvents);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, Event>> getEventById(String id) async {
    try {
      final event = await remoteDataSource.getEventById(id);
      await localDataSource.cacheEvent(event);
      return Right(event);
    } on Exception catch (e) {
      // Try to get cached event
      try {
        final cachedEvent = await localDataSource.getCachedEventById(id);
        if (cachedEvent != null) {
          return Right(cachedEvent);
        }
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<Event>>> getMyEvents({
    required int page,
    required int limit,
  }) async {
    try {
      final events = await remoteDataSource.getMyEvents(
        page: page,
        limit: limit,
      );
      return Right(events);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, EventRegistration>> registerForEvent(String eventId) async {
    try {
      final registration = await remoteDataSource.registerForEvent(eventId);
      await localDataSource.cacheRegistration(registration);
      return Right(registration);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> cancelRegistration(String eventId) async {
    try {
      await remoteDataSource.cancelRegistration(eventId);
      return const Right(null);
    } on Exception catch (e) {
      return Left(ServerFailure(message: e.toString()));
    }
  }

  @override
  Future<Either<Failure, EventRegistration?>> getRegistrationStatus(String eventId) async {
    try {
      final registration = await remoteDataSource.getRegistrationStatus(eventId);
      if (registration != null) {
        await localDataSource.cacheRegistration(registration);
      }
      return Right(registration);
    } on Exception catch (e) {
      // Try cached registration
      try {
        final cachedRegistration = await localDataSource.getCachedRegistration(eventId);
        return Right(cachedRegistration);
      } catch (_) {
        // Ignore cache errors
      }
      return Left(ServerFailure(message: e.toString()));
    }
  }
}
