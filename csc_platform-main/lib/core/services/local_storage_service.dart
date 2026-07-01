import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../errors/exceptions.dart';

/// Local storage service for caching data
class LocalStorageService {
  final SharedPreferences _prefs;

  LocalStorageService({required SharedPreferences prefs}) : _prefs = prefs;

  // String operations
  Future<bool> setString(String key, String value) async {
    return _prefs.setString(key, value);
  }

  String? getString(String key) {
    return _prefs.getString(key);
  }

  // Int operations
  Future<bool> setInt(String key, int value) async {
    return _prefs.setInt(key, value);
  }

  int? getInt(String key) {
    return _prefs.getInt(key);
  }

  // Bool operations
  Future<bool> setBool(String key, bool value) async {
    return _prefs.setBool(key, value);
  }

  bool? getBool(String key) {
    return _prefs.getBool(key);
  }

  // JSON operations
  Future<bool> setJson(String key, Map<String, dynamic> value) async {
    try {
      final jsonString = jsonEncode(value);
      return _prefs.setString(key, jsonString);
    } catch (e) {
      throw CacheException(
        message: 'Failed to save data',
        originalError: e,
      );
    }
  }

  Map<String, dynamic>? getJson(String key) {
    try {
      final jsonString = _prefs.getString(key);
      if (jsonString == null) return null;
      return jsonDecode(jsonString) as Map<String, dynamic>;
    } catch (e) {
      throw CacheException(
        message: 'Failed to read data',
        originalError: e,
      );
    }
  }

  // List of JSON objects
  Future<bool> setJsonList(String key, List<Map<String, dynamic>> value) async {
    try {
      final jsonString = jsonEncode(value);
      return _prefs.setString(key, jsonString);
    } catch (e) {
      throw CacheException(
        message: 'Failed to save data',
        originalError: e,
      );
    }
  }

  List<Map<String, dynamic>>? getJsonList(String key) {
    try {
      final jsonString = _prefs.getString(key);
      if (jsonString == null) return null;
      final list = jsonDecode(jsonString) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (e) {
      throw CacheException(
        message: 'Failed to read data',
        originalError: e,
      );
    }
  }

  // Remove operation
  Future<bool> remove(String key) async {
    return _prefs.remove(key);
  }

  // Clear all
  Future<bool> clear() async {
    return _prefs.clear();
  }

  // Check if key exists
  bool containsKey(String key) {
    return _prefs.containsKey(key);
  }
}
