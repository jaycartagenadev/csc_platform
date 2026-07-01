import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/announcements/presentation/pages/announcements_page.dart';
import '../../features/announcements/presentation/pages/announcement_detail_page.dart';
import '../../features/events/presentation/pages/events_page.dart';
import '../../features/events/presentation/pages/event_detail_page.dart';
import '../../features/events/presentation/pages/qr_scanner_page.dart';
import '../../features/events/presentation/pages/event_qr_display_page.dart';
import '../../features/elections/presentation/pages/elections_page.dart';
import '../../features/elections/presentation/pages/election_detail_page.dart';
import '../../features/elections/presentation/pages/voting_page.dart';
import '../../features/elections/presentation/pages/vote_confirmation_page.dart';
import '../../features/elections/domain/entities/election.dart';
import '../../features/files/presentation/pages/files_page.dart';
import '../../features/profile/presentation/pages/profile_page.dart';
import '../../features/profile/presentation/pages/edit_profile_page.dart';
import '../../features/profile/presentation/pages/notifications_settings_page.dart';
import '../../features/profile/presentation/pages/activity_history_page.dart';
import '../../features/profile/presentation/pages/help_support_page.dart';
import '../../features/profile/presentation/pages/privacy_policy_page.dart';
import '../../features/main/presentation/pages/main_page.dart';

/// Route names
class Routes {
  Routes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String main = '/main';
  static const String home = '/home';
  static const String announcements = '/announcements';
  static const String announcementDetail = '/announcements/:id';
  static const String events = '/events';
  static const String eventDetail = '/events/:id';
  static const String qrScanner = '/events/:id/scan';
  static const String qrDisplay = '/events/:id/qr';
  static const String elections = '/elections';
  static const String electionDetail = '/elections/:id';
  static const String voting = '/elections/:id/vote';
  static const String voteConfirmation = '/elections/:id/confirmation';
  static const String files = '/files';
  static const String profile = '/profile';
  static const String editProfile = '/profile/edit';
  static const String notificationsSettings = '/profile/notifications';
  static const String activityHistory = '/profile/activity';
  static const String helpSupport = '/profile/help';
  static const String privacyPolicy = '/profile/privacy';
}

/// App router configuration
class AppRouter {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _shellNavigatorKey = GlobalKey<NavigatorState>();

  /// Expose the root navigator key for deep linking from notifications
  static GlobalKey<NavigatorState> get navigatorKey => _rootNavigatorKey;

  static GoRouter get router => _router;

  static final _router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: Routes.splash,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      // Add auth-based redirects here if needed
      return null;
    },
    routes: [
      // Splash
      GoRoute(
        path: Routes.splash,
        builder: (context, state) => const SplashPage(),
      ),

      // Login
      GoRoute(
        path: Routes.login,
        builder: (context, state) => const LoginPage(),
      ),

      // Main shell with bottom navigation
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => MainPage(child: child),
        routes: [
          // Home
          GoRoute(
            path: Routes.home,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: HomePage()),
          ),

          // Announcements
          GoRoute(
            path: Routes.announcements,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: AnnouncementsPage()),
          ),

          // Events
          GoRoute(
            path: Routes.events,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: EventsPage()),
          ),

          // Elections
          GoRoute(
            path: Routes.elections,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ElectionsPage()),
          ),

          // Profile
          GoRoute(
            path: Routes.profile,
            pageBuilder: (context, state) =>
                const NoTransitionPage(child: ProfilePage()),
          ),
        ],
      ),

      // Announcement Detail (outside shell)
      GoRoute(
        path: Routes.announcementDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return AnnouncementDetailPage(announcementId: id);
        },
      ),

      // Event Detail (outside shell)
      GoRoute(
        path: Routes.eventDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return EventDetailPage(eventId: id);
        },
      ),

      // QR Scanner (outside shell)
      GoRoute(
        path: Routes.qrScanner,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return QrScannerPage(eventId: id);
        },
      ),

      // QR Display for officers (outside shell)
      GoRoute(
        path: Routes.qrDisplay,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final eventTitle = state.uri.queryParameters['title'] ?? 'Event';
          return EventQrDisplayPage(eventId: id, eventTitle: eventTitle);
        },
      ),

      // Election Detail (outside shell)
      GoRoute(
        path: Routes.electionDetail,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return ElectionDetailPage(electionId: id);
        },
      ),

      // Voting Page (outside shell)
      GoRoute(
        path: Routes.voting,
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return VotingPage(electionId: id);
        },
      ),

      // Vote Confirmation Page (outside shell)
      GoRoute(
        path: Routes.voteConfirmation,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>;
          final election = extra['election'] as Election;
          final votes = extra['votes'] as Map<String, List<String>>;
          return VoteConfirmationPage(election: election, votes: votes);
        },
      ),

      // Files
      GoRoute(
        path: Routes.files,
        builder: (context, state) => const FilesPage(),
      ),

      // Edit Profile
      GoRoute(
        path: Routes.editProfile,
        builder: (context, state) => const EditProfilePage(),
      ),

      // Notifications Settings
      GoRoute(
        path: Routes.notificationsSettings,
        builder: (context, state) => const NotificationsSettingsPage(),
      ),

      // Activity History
      GoRoute(
        path: Routes.activityHistory,
        builder: (context, state) => const ActivityHistoryPage(),
      ),

      // Help & Support
      GoRoute(
        path: Routes.helpSupport,
        builder: (context, state) => const HelpSupportPage(),
      ),

      // Privacy Policy
      GoRoute(
        path: Routes.privacyPolicy,
        builder: (context, state) => const PrivacyPolicyPage(),
      ),
    ],
  );
}
