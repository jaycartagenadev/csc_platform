import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/document_model.dart';
import '../models/folder_model.dart';
import '../../domain/entities/document.dart' show DocumentPermission;

/// Remote data source for files and documents using Firestore
abstract class FileRemoteDataSource {
  /// Get root folders accessible to current user
  Future<List<FolderModel>> getRootFolders();

  /// Get folder contents (subfolders and documents)
  Future<FolderContentsResponse> getFolderContents(String folderId);

  /// Get document by ID
  Future<DocumentModel> getDocumentById(String id);

  /// Search documents
  Future<List<DocumentModel>> searchDocuments({
    required String query,
    String? folderId,
    int page = 1,
    int limit = 20,
  });

  /// Get download URL for document
  Future<String> getDownloadUrl(String documentId);

  /// Get recently accessed documents
  Future<List<DocumentModel>> getRecentDocuments({int limit = 10});

  /// Stream of folders for real-time updates
  Stream<List<FolderModel>> watchFolders(String? parentId);

  /// Stream of documents in a folder
  Stream<List<DocumentModel>> watchDocuments(String folderId);
}

/// Response containing folder contents
class FolderContentsResponse {
  final FolderModel folder;
  final List<FolderModel> subfolders;
  final List<DocumentModel> documents;

  const FolderContentsResponse({
    required this.folder,
    required this.subfolders,
    required this.documents,
  });
}

/// Implementation of FileRemoteDataSource using Firestore
class FileRemoteDataSourceImpl implements FileRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FileRemoteDataSourceImpl({
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  @override
  Future<List<FolderModel>> getRootFolders() async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('folders')
        .where('parentId', isNull: true)
        .get();

    var folders = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => FolderModel.fromFirestore(doc))
        .toList();

    if (folders.isEmpty) {
      // Return mock data if no folders exist yet
      return _getMockRootFolders();
    }

    // Sort by name ascending
    folders.sort((a, b) => a.name.compareTo(b.name));

    return folders;
  }

  @override
  Future<FolderContentsResponse> getFolderContents(String folderId) async {
    // Get the folder
    final folderDoc = await _firestore.collection('folders').doc(folderId).get();
    
    if (!folderDoc.exists) {
      throw Exception('Folder not found');
    }

    final folder = FolderModel.fromFirestore(folderDoc);

    // Simple query to avoid composite index requirement
    final subfoldersSnapshot = await _firestore
        .collection('folders')
        .where('parentId', isEqualTo: folderId)
        .get();

    var subfolders = subfoldersSnapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => FolderModel.fromFirestore(doc))
        .toList();
    
    // Sort by name ascending
    subfolders.sort((a, b) => a.name.compareTo(b.name));

    // Simple query to avoid composite index requirement
    final documentsSnapshot = await _firestore
        .collection('documents')
        .where('folderId', isEqualTo: folderId)
        .get();

    var documents = documentsSnapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => DocumentModel.fromFirestore(doc))
        .toList();
    
    // Sort by name ascending
    documents.sort((a, b) => a.name.compareTo(b.name));

    return FolderContentsResponse(
      folder: folder,
      subfolders: subfolders,
      documents: documents,
    );
  }

  @override
  Future<DocumentModel> getDocumentById(String id) async {
    final doc = await _firestore.collection('documents').doc(id).get();

    if (!doc.exists) {
      throw Exception('Document not found');
    }

    return DocumentModel.fromFirestore(doc);
  }

  @override
  Future<List<DocumentModel>> searchDocuments({
    required String query,
    String? folderId,
    int page = 1,
    int limit = 20,
  }) async {
    Query<Map<String, dynamic>> baseQuery = _firestore
        .collection('documents')
        .where('isArchived', isEqualTo: false);

    if (folderId != null) {
      baseQuery = baseQuery.where('folderId', isEqualTo: folderId);
    }

    final snapshot = await baseQuery.get();

    // Filter by search query locally
    final queryLower = query.toLowerCase();
    final results = snapshot.docs
        .map((doc) => DocumentModel.fromFirestore(doc))
        .where((doc) {
          return doc.name.toLowerCase().contains(queryLower) ||
              (doc.description?.toLowerCase().contains(queryLower) ?? false);
        })
        .toList();

    return results;
  }

  @override
  Future<String> getDownloadUrl(String documentId) async {
    // First get the document to find its storage path
    final doc = await _firestore.collection('documents').doc(documentId).get();

    if (!doc.exists) {
      throw Exception('Document not found');
    }

    final data = doc.data()!;
    final storagePath = data['storagePath'] as String?;
    final downloadUrl = data['downloadUrl'] as String?;

    // If we have a direct download URL, use it
    if (downloadUrl != null && downloadUrl.isNotEmpty) {
      return downloadUrl;
    }

    // Otherwise, get URL from Firebase Storage
    if (storagePath != null && storagePath.isNotEmpty) {
      final ref = _storage.ref(storagePath);
      return await ref.getDownloadURL();
    }

    throw Exception('No download URL or storage path found');
  }

  @override
  Future<List<DocumentModel>> getRecentDocuments({int limit = 10}) async {
    // Simple query to avoid composite index requirement
    final snapshot = await _firestore
        .collection('documents')
        .get();

    var documents = snapshot.docs
        .where((doc) {
          final data = doc.data();
          return data['isArchived'] != true;
        })
        .map((doc) => DocumentModel.fromFirestore(doc))
        .toList();

    if (documents.isEmpty) {
      // Return mock data if no documents exist yet
      return _getMockRecentDocuments();
    }

    // Sort by updatedAt descending
    documents.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    
    // Limit results
    if (documents.length > limit) {
      documents = documents.take(limit).toList();
    }

    return documents;
  }

  @override
  Stream<List<FolderModel>> watchFolders(String? parentId) {
    // Simple query to avoid composite index requirement
    Query<Map<String, dynamic>> query;

    if (parentId == null) {
      query = _firestore.collection('folders').where('parentId', isNull: true);
    } else {
      query = _firestore.collection('folders').where('parentId', isEqualTo: parentId);
    }

    return query.snapshots().map((snapshot) {
      var folders = snapshot.docs
          .where((doc) {
            final data = doc.data();
            return data['isArchived'] != true;
          })
          .map((doc) => FolderModel.fromFirestore(doc))
          .toList();
      
      // Sort by name ascending
      folders.sort((a, b) => a.name.compareTo(b.name));
      
      return folders;
    });
  }

  @override
  Stream<List<DocumentModel>> watchDocuments(String folderId) {
    // Simple query to avoid composite index requirement
    return _firestore
        .collection('documents')
        .where('folderId', isEqualTo: folderId)
        .snapshots()
        .map((snapshot) {
      var documents = snapshot.docs
          .where((doc) {
            final data = doc.data();
            return data['isArchived'] != true;
          })
          .map((doc) => DocumentModel.fromFirestore(doc))
          .toList();
      
      // Sort by name ascending
      documents.sort((a, b) => a.name.compareTo(b.name));
      
      return documents;
    });
  }

  /// Mock data for development when Firestore is empty
  List<FolderModel> _getMockRootFolders() {
    return [
      FolderModel(
        id: 'folder-1',
        name: 'Official Documents',
        description: 'Official CSC documents and forms',
        permission: DocumentPermission.students,
        documentCount: 5,
        subfolderCount: 2,
        createdAt: DateTime.now().subtract(const Duration(days: 30)),
        updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
      FolderModel(
        id: 'folder-2',
        name: 'Meeting Minutes',
        description: 'CSC meeting minutes and records',
        permission: DocumentPermission.students,
        documentCount: 12,
        subfolderCount: 0,
        createdAt: DateTime.now().subtract(const Duration(days: 60)),
        updatedAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      FolderModel(
        id: 'folder-3',
        name: 'Event Resources',
        description: 'Resources for upcoming events',
        permission: DocumentPermission.students,
        documentCount: 8,
        subfolderCount: 3,
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
        updatedAt: DateTime.now(),
      ),
    ];
  }

  List<DocumentModel> _getMockRecentDocuments() {
    return [
      DocumentModel(
        id: 'doc-recent-1',
        name: 'Latest Announcement.pdf',
        mimeType: 'application/pdf',
        sizeInBytes: 1024 * 150,
        downloadUrl: 'https://example.com/docs/latest.pdf',
        folderId: 'folder-1',
        uploadedById: 'user-1',
        uploadedByName: 'Admin User',
        permission: DocumentPermission.students,
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
        updatedAt: DateTime.now(),
      ),
    ];
  }
}
