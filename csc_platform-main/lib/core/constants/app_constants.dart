/// Application-wide constants
class AppConstants {
  AppConstants._();

  // App Info
  static const String appName = 'CSC Platform';
  static const String appVersion = '1.0.0';

  // API Endpoints (PostgreSQL backend)
  static const String baseUrl = 'https://api.csc-platform.com';
  static const String apiVersion = '/api/v1';

  // Timeouts
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // Pagination
  static const int defaultPageSize = 20;

  // Cache
  static const Duration cacheDuration = Duration(hours: 1);
  static const Duration offlineCacheDuration = Duration(days: 7);

  // QR Code
  static const Duration qrCodeValidityDuration = Duration(minutes: 5);
}
