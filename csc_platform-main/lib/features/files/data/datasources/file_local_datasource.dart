import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/document_model.dart';
import '../models/folder_model.dart';

/// Local data source for caching files and folders
abstract class FileLocalDataSource {
  /// Get cached root folders
  Future<List<FolderModel>?> getCachedRootFolders();

  /// Cache root folders
  Future<void> cacheRootFolders(List<FolderModel> folders);

  /// Get cached folder contents
  Future<CachedFolderContents?> getCachedFolderContents(String folderId);

  /// Cache folder contents
  Future<void> cacheFolderContents(
    String folderId,
    FolderModel folder,
    List<FolderModel> subfolders,
    List<DocumentModel> documents,
  );

  /// Get cached document
  Future<DocumentModel?> getCachedDocument(String id);

  /// Cache document
  Future<void> cacheDocument(DocumentModel document);

  /// Get recent documents from cache
  Future<List<DocumentModel>?> getCachedRecentDocuments();

  /// Cache recent documents
  Future<void> cacheRecentDocuments(List<DocumentModel> documents);

  /// Track document access for recent history
  Future<void> trackDocumentAccess(String documentId);

  /// Clear all cached data
  Future<void> clearCache();
}

/// Cached folder contents
class CachedFolderContents {
  final FolderModel folder;
  final List<FolderModel> subfolders;
  final List<DocumentModel> documents;
  final DateTime cachedAt;

  const CachedFolderContents({
    required this.folder,
    required this.subfolders,
    required this.documents,
    required this.cachedAt,
  });

  bool get isStale =>
      DateTime.now().difference(cachedAt).inMinutes > 30;
}

/// Implementation of FileLocalDataSource using SharedPreferences
class FileLocalDataSourceImpl implements FileLocalDataSource {
  final SharedPreferences _prefs;

  static const String _rootFoldersKey = 'cached_root_folders';
  static const String _folderContentsPrefix = 'cached_folder_';
  static const String _documentPrefix = 'cached_document_';
  static const String _recentDocumentsKey = 'cached_recent_documents';
  static const String _accessHistoryKey = 'document_access_history';

  FileLocalDataSourceImpl(this._prefs);

  @override
  Future<List<FolderModel>?> getCachedRootFolders() async {
    final jsonString = _prefs.getString(_rootFoldersKey);
    if (jsonString == null) return null;
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((j) => FolderModel.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheRootFolders(List<FolderModel> folders) async {
    final jsonList = folders.map((f) => f.toJson()).toList();
    await _prefs.setString(_rootFoldersKey, json.encode(jsonList));
  }

  @override
  Future<CachedFolderContents?> getCachedFolderContents(String folderId) async {
    final jsonString = _prefs.getString('$_folderContentsPrefix$folderId');
    if (jsonString == null) return null;
    try {
      final Map<String, dynamic> jsonMap = json.decode(jsonString);
      return CachedFolderContents(
        folder: FolderModel.fromJson(jsonMap['folder'] as Map<String, dynamic>),
        subfolders: (jsonMap['subfolders'] as List<dynamic>)
            .map((j) => FolderModel.fromJson(j as Map<String, dynamic>))
            .toList(),
        documents: (jsonMap['documents'] as List<dynamic>)
            .map((j) => DocumentModel.fromJson(j as Map<String, dynamic>))
            .toList(),
        cachedAt: DateTime.parse(jsonMap['cachedAt'] as String),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheFolderContents(
    String folderId,
    FolderModel folder,
    List<FolderModel> subfolders,
    List<DocumentModel> documents,
  ) async {
    final jsonMap = {
      'folder': folder.toJson(),
      'subfolders': subfolders.map((f) => f.toJson()).toList(),
      'documents': documents.map((d) => d.toJson()).toList(),
      'cachedAt': DateTime.now().toIso8601String(),
    };
    await _prefs.setString('$_folderContentsPrefix$folderId', json.encode(jsonMap));
  }

  @override
  Future<DocumentModel?> getCachedDocument(String id) async {
    final jsonString = _prefs.getString('$_documentPrefix$id');
    if (jsonString == null) return null;
    try {
      return DocumentModel.fromJson(json.decode(jsonString) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheDocument(DocumentModel document) async {
    await _prefs.setString('$_documentPrefix${document.id}', json.encode(document.toJson()));
  }

  @override
  Future<List<DocumentModel>?> getCachedRecentDocuments() async {
    final jsonString = _prefs.getString(_recentDocumentsKey);
    if (jsonString == null) return null;
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((j) => DocumentModel.fromJson(j as Map<String, dynamic>)).toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> cacheRecentDocuments(List<DocumentModel> documents) async {
    final jsonList = documents.map((d) => d.toJson()).toList();
    await _prefs.setString(_recentDocumentsKey, json.encode(jsonList));
  }

  @override
  Future<void> trackDocumentAccess(String documentId) async {
    final accessList = _prefs.getStringList(_accessHistoryKey) ?? [];
    // Remove existing entry if present
    accessList.remove(documentId);
    // Add to front (most recent)
    accessList.insert(0, documentId);
    // Keep only last 20 items
    if (accessList.length > 20) {
      accessList.removeRange(20, accessList.length);
    }
    await _prefs.setStringList(_accessHistoryKey, accessList);
  }

  @override
  Future<void> clearCache() async {
    final keys = _prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith(_folderContentsPrefix) ||
          key.startsWith(_documentPrefix) ||
          key == _rootFoldersKey ||
          key == _recentDocumentsKey ||
          key == _accessHistoryKey) {
        await _prefs.remove(key);
      }
    }
  }
}
