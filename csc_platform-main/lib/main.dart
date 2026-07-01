import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/di/injection_container.dart' as di;
import 'core/services/push_notification_service.dart';
import 'core/services/firestore_notification_listener.dart';

// Feature BLoCs
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/announcements/presentation/bloc/announcements_bloc.dart';
import 'features/events/presentation/bloc/events_bloc.dart';
import 'features/events/presentation/bloc/attendance_bloc.dart';
import 'features/elections/presentation/bloc/elections_bloc.dart';
import 'features/files/presentation/bloc/files_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase with platform-specific options
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Set up background message handler (must be top-level)
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

  // Initialize dependency injection
  await di.init();

  // Initialize push notifications
  await di.sl<PushNotificationService>().initialize();

  // Start Firestore real-time listeners for local notifications
  di.sl<FirestoreNotificationListener>().startListening();

  runApp(const CscPlatformApp());
}

/// Campus Student Council Platform main application
class CscPlatformApp extends StatelessWidget {
  const CscPlatformApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(create: (_) => di.sl<AuthBloc>()),
        BlocProvider<AnnouncementsBloc>(
          create: (_) => di.sl<AnnouncementsBloc>(),
        ),
        BlocProvider<EventsBloc>(create: (_) => di.sl<EventsBloc>()),
        BlocProvider<AttendanceBloc>(create: (_) => di.sl<AttendanceBloc>()),
        BlocProvider<ElectionsBloc>(create: (_) => di.sl<ElectionsBloc>()),
        BlocProvider<FilesBloc>(create: (_) => di.sl<FilesBloc>()),
      ],
      child: MaterialApp.router(
        title: 'CSC Platform',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
