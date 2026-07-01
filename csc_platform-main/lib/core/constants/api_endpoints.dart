/// API endpoint paths
class ApiEndpoints {
  ApiEndpoints._();

  // Authentication
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String refreshToken = '/auth/refresh';
  static const String verifyToken = '/auth/verify';

  // User
  static const String userProfile = '/users/profile';
  static const String userById = '/users'; // + /{id}

  // Announcements
  static const String announcements = '/announcements';
  static const String announcementById = '/announcements'; // + /{id}

  // Events
  static const String events = '/events';
  static const String eventById = '/events'; // + /{id}
  static const String eventAttendance = '/events'; // + /{id}/attendance

  // Elections
  static const String elections = '/elections';
  static const String electionById = '/elections'; // + /{id}
  static const String candidates = '/elections'; // + /{id}/candidates
  static const String vote = '/elections'; // + /{id}/vote
  static const String voteStatus = '/elections'; // + /{id}/vote-status

  // Files
  static const String files = '/files';
  static const String fileById = '/files'; // + /{id}
  static const String fileDownload = '/files'; // + /{id}/download
}
