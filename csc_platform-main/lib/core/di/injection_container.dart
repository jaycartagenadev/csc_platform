import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../network/api_client.dart';
import '../network/network_info.dart';
import '../services/local_storage_service.dart';
import '../services/cache_manager.dart';
import '../services/push_notification_service.dart';
import '../services/firestore_notification_listener.dart';

// Feature imports - Auth
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/login_with_student_id_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/get_current_user_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

// Feature imports - Announcements
import '../../features/announcements/data/datasources/announcements_local_datasource.dart';
import '../../features/announcements/data/datasources/announcements_remote_datasource.dart';
import '../../features/announcements/data/repositories/announcements_repository_impl.dart';
import '../../features/announcements/domain/repositories/announcements_repository.dart';
import '../../features/announcements/domain/usecases/get_announcements_usecase.dart';
import '../../features/announcements/domain/usecases/get_announcement_detail_usecase.dart';
import '../../features/announcements/presentation/bloc/announcements_bloc.dart';

// Feature imports - Events
import '../../features/events/data/datasources/event_local_datasource.dart';
import '../../features/events/data/datasources/event_remote_datasource.dart';
import '../../features/events/data/repositories/event_repository_impl.dart';
import '../../features/events/domain/repositories/event_repository.dart';
import '../../features/events/domain/usecases/get_events_usecase.dart';
import '../../features/events/domain/usecases/get_event_detail_usecase.dart';
import '../../features/events/domain/usecases/register_for_event_usecase.dart';
import '../../features/events/domain/usecases/check_in_usecase.dart';
import '../../features/events/domain/usecases/record_student_attendance_usecase.dart';
import '../../features/events/presentation/bloc/events_bloc.dart';
import '../../features/events/presentation/bloc/attendance_bloc.dart';
import '../../features/events/data/datasources/attendance_remote_datasource.dart';
import '../../features/events/data/datasources/attendance_local_datasource.dart';
import '../../features/events/data/repositories/attendance_repository_impl.dart';

// Feature imports - Elections
import '../../features/elections/data/datasources/election_remote_datasource.dart';
import '../../features/elections/data/datasources/election_local_datasource.dart';
import '../../features/elections/data/repositories/election_repository_impl.dart';
import '../../features/elections/domain/repositories/election_repository.dart';
import '../../features/elections/domain/usecases/get_elections_usecase.dart';
import '../../features/elections/domain/usecases/get_election_detail_usecase.dart';
import '../../features/elections/domain/usecases/submit_votes_usecase.dart';
import '../../features/elections/presentation/bloc/elections_bloc.dart';

// Feature imports - Files
import '../../features/files/data/datasources/file_remote_datasource.dart';
import '../../features/files/data/datasources/file_local_datasource.dart';
import '../../features/files/data/repositories/file_repository_impl.dart';
import '../../features/files/domain/repositories/file_repository.dart';
import '../../features/files/presentation/bloc/files_bloc.dart';

final sl = GetIt.instance;

/// Alias for initializeDependencies
Future<void> init() => initializeDependencies();

Future<void> initializeDependencies() async {
  // External
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton(() => sharedPreferences);
  sl.registerLazySingleton(() => Connectivity());

  // Firebase
  sl.registerLazySingleton(() => FirebaseFirestore.instance);
  // Note: Using Firestore-based auth instead of FirebaseAuth

  // Core
  sl.registerLazySingleton(() => ApiClient());
  sl.registerLazySingleton<NetworkInfo>(
    () => NetworkInfoImpl(connectivity: sl()),
  );
  sl.registerLazySingleton(
    () => LocalStorageService(prefs: sl()),
  );
  sl.registerLazySingleton(
    () => CacheManager(sl()),
  );

  // Push Notifications
  sl.registerLazySingleton(
    () => PushNotificationService(
      prefs: sl(),
      firestore: sl(),
    ),
  );

  // Firestore Notification Listener (real-time local notifications)
  sl.registerLazySingleton(
    () => FirestoreNotificationListener(
      firestore: sl(),
      prefs: sl(),
    ),
  );

  // ============ AUTH FEATURE ============
  // Data sources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<AuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(storage: sl()),
  );

  // Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => LoginUseCase(sl()));
  sl.registerLazySingleton(() => LoginWithStudentIdUseCase(sl()));
  sl.registerLazySingleton(() => LogoutUseCase(sl()));
  sl.registerLazySingleton(() => GetCurrentUserUseCase(sl()));

  // BLoC
  sl.registerFactory(
    () => AuthBloc(
      loginUseCase: sl(),
      loginWithStudentIdUseCase: sl(),
      logoutUseCase: sl(),
      getCurrentUserUseCase: sl(),
    ),
  );

  // ============ ANNOUNCEMENTS FEATURE ============
  // Data sources
  sl.registerLazySingleton<AnnouncementsRemoteDataSource>(
    () => AnnouncementsRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<AnnouncementsLocalDataSource>(
    () => AnnouncementsLocalDataSourceImpl(storage: sl()),
  );

  // Repository
  sl.registerLazySingleton<AnnouncementsRepository>(
    () => AnnouncementsRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetAnnouncementsUseCase(sl()));
  sl.registerLazySingleton(() => GetAnnouncementDetailUseCase(sl()));

  // BLoC
  sl.registerFactory(
    () => AnnouncementsBloc(
      getAnnouncementsUseCase: sl(),
      getAnnouncementDetailUseCase: sl(),
    ),
  );

  // ============ EVENTS FEATURE ============
  // Data sources
  sl.registerLazySingleton<EventRemoteDataSource>(
    () => EventRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<EventLocalDataSource>(
    () => EventLocalDataSourceImpl(),
  );
  sl.registerLazySingleton<AttendanceRemoteDataSource>(
    () => AttendanceRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<AttendanceLocalDataSource>(
    () => AttendanceLocalDataSourceImpl(sl()),
  );

  // Repository
  sl.registerLazySingleton<EventRepository>(
    () => EventRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );
  sl.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetEventsUseCase(sl()));
  sl.registerLazySingleton(() => GetEventDetailUseCase(sl()));
  sl.registerLazySingleton(() => RegisterForEventUseCase(sl()));
  sl.registerLazySingleton(() => CheckInWithQRUseCase(sl()));
  sl.registerLazySingleton(() => RecordStudentAttendanceUseCase(sl()));

  // BLoC
  sl.registerFactory(
    () => EventsBloc(
      getEventsUseCase: sl(),
      getEventDetailUseCase: sl(),
      registerForEventUseCase: sl(),
      eventRepository: sl(),
    ),
  );
  sl.registerFactory(
    () => AttendanceBloc(
      checkInWithQRUseCase: sl(),
      recordStudentAttendanceUseCase: sl(),
      attendanceRepository: sl(),
      localDataSource: sl<AttendanceLocalDataSource>(),
    ),
  );

  // ============ ELECTIONS FEATURE ============
  // Data sources
  sl.registerLazySingleton<ElectionRemoteDataSource>(
    () => ElectionRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<ElectionLocalDataSource>(
    () => ElectionLocalDataSourceImpl(),
  );

  // Repository
  sl.registerLazySingleton<ElectionRepository>(
    () => ElectionRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetElectionsUseCase(sl()));
  sl.registerLazySingleton(() => GetElectionDetailUseCase(sl()));
  sl.registerLazySingleton(() => SubmitVotesUseCase(sl()));

  // BLoC
  sl.registerFactory(
    () => ElectionsBloc(
      getElectionsUseCase: sl(),
      getElectionDetailUseCase: sl(),
      submitVotesUseCase: sl(),
      electionRepository: sl(),
    ),
  );

  // ============ FILES FEATURE ============
  // Data sources
  sl.registerLazySingleton<FileRemoteDataSource>(
    () => FileRemoteDataSourceImpl(
      firestore: sl<FirebaseFirestore>(),
    ),
  );
  sl.registerLazySingleton<FileLocalDataSource>(
    () => FileLocalDataSourceImpl(sl()),
  );

  // Repository
  sl.registerLazySingleton<FileRepository>(
    () => FileRepositoryImpl(
      remoteDataSource: sl(),
      localDataSource: sl(),
    ),
  );

  // BLoC
  sl.registerFactory(
    () => FilesBloc(
      repository: sl(),
    ),
  );
}
