import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_model.dart';

/// Local data source interface for attendance (offline support)
abstract class AttendanceLocalDataSource {
  /// Queue offline check-in
  Future<void> queueOfflineCheckIn({
    required String eventId,
    required String checkInMethod,
    required DateTime checkInTime,
  });

  /// Get pending offline check-ins
  Future<List<Map<String, dynamic>>> getPendingOfflineCheckIns();

  /// Clear synced offline check-ins
  Future<void> clearSyncedCheckIns(List<String> syncedIds);

  /// Cache attendance record
  Future<void> cacheAttendance(AttendanceModel attendance);

  /// Get cached attendance
  Future<AttendanceModel?> getCachedAttendance(String eventId);

  /// Cache attendance history
  Future<void> cacheAttendanceHistory(List<AttendanceModel> records);

  /// Get cached attendance history
  Future<List<AttendanceModel>> getCachedAttendanceHistory();
}

/// Implementation of AttendanceLocalDataSource
class AttendanceLocalDataSourceImpl implements AttendanceLocalDataSource {
  final SharedPreferences _prefs;

  static const String _offlineQueueKey = 'offline_check_ins';
  static const String _attendancePrefix = 'attendance_';
  static const String _attendanceHistoryKey = 'attendance_history';

  AttendanceLocalDataSourceImpl(this._prefs);

  @override
  Future<void> queueOfflineCheckIn({
    required String eventId,
    required String checkInMethod,
    required DateTime checkInTime,
  }) async {
    final queue = await getPendingOfflineCheckIns();
    final queueId = '${eventId}_${checkInTime.millisecondsSinceEpoch}';
    queue.add({
      'id': queueId,
      'eventId': eventId,
      'checkInMethod': checkInMethod,
      'checkInTime': checkInTime.toIso8601String(),
    });
    await _prefs.setString(_offlineQueueKey, json.encode(queue));
  }

  @override
  Future<List<Map<String, dynamic>>> getPendingOfflineCheckIns() async {
    final jsonString = _prefs.getString(_offlineQueueKey);
    if (jsonString == null) return [];
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> clearSyncedCheckIns(List<String> syncedIds) async {
    final queue = await getPendingOfflineCheckIns();
    queue.removeWhere((item) => syncedIds.contains(item['id']));
    await _prefs.setString(_offlineQueueKey, json.encode(queue));
  }

  @override
  Future<void> cacheAttendance(AttendanceModel attendance) async {
    await _prefs.setString(
      '$_attendancePrefix${attendance.eventId}',
      json.encode(attendance.toJson()),
    );
  }

  @override
  Future<AttendanceModel?> getCachedAttendance(String eventId) async {
    final jsonString = _prefs.getString('$_attendancePrefix$eventId');
    if (jsonString == null) return null;
    try {
      return AttendanceModel.fromJson(json.decode(jsonString) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheAttendanceHistory(List<AttendanceModel> records) async {
    final jsonList = records.map((r) => r.toJson()).toList();
    await _prefs.setString(_attendanceHistoryKey, json.encode(jsonList));
  }

  @override
  Future<List<AttendanceModel>> getCachedAttendanceHistory() async {
    final jsonString = _prefs.getString(_attendanceHistoryKey);
    if (jsonString == null) return [];
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList
          .map((j) => AttendanceModel.fromJson(j as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
