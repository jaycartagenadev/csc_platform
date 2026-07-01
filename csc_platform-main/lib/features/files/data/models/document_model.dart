import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/document.dart';

/// Document model with Firestore serialization
class DocumentModel extends Document {
  const DocumentModel({
    required super.id,
    required super.name,
    super.description,
    required super.mimeType,
    required super.sizeInBytes,
    required super.downloadUrl,
    super.thumbnailUrl,
    required super.folderId,
    required super.uploadedById,
    required super.uploadedByName,
    required super.permission,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create a DocumentModel from a Firestore document snapshot
  factory DocumentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return DocumentModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      mimeType: data['mimeType'] as String? ?? data['mime_type'] as String? ?? 'application/octet-stream',
      sizeInBytes: data['sizeInBytes'] as int? ?? data['size_in_bytes'] as int? ?? 0,
      downloadUrl: data['downloadUrl'] as String? ?? data['download_url'] as String? ?? '',
      thumbnailUrl: data['thumbnailUrl'] as String? ?? data['thumbnail_url'] as String?,
      folderId: data['folderId'] as String? ?? data['folder_id'] as String? ?? '',
      uploadedById: data['uploadedById'] as String? ?? data['uploaded_by_id'] as String? ?? '',
      uploadedByName: data['uploadedByName'] as String? ?? data['uploaded_by_name'] as String? ?? 'Unknown',
      permission: DocumentPermission.fromString(
        data['permission'] as String? ?? 'students',
      ),
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      mimeType: json['mime_type'] as String? ?? json['mimeType'] as String? ?? 'application/octet-stream',
      sizeInBytes: json['size_in_bytes'] as int? ?? json['sizeInBytes'] as int? ?? 0,
      downloadUrl: json['download_url'] as String? ?? json['downloadUrl'] as String? ?? '',
      thumbnailUrl: json['thumbnail_url'] as String? ?? json['thumbnailUrl'] as String?,
      folderId: json['folder_id'] as String? ?? json['folderId'] as String? ?? '',
      uploadedById: json['uploaded_by_id'] as String? ?? json['uploadedById'] as String? ?? '',
      uploadedByName: json['uploaded_by_name'] as String? ?? json['uploadedByName'] as String? ?? 'Unknown',
      permission: DocumentPermission.fromString(
        json['permission'] as String? ?? 'students',
      ),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : json['createdAt'] != null
              ? (json['createdAt'] as Timestamp).toDate()
              : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : json['updatedAt'] != null
              ? (json['updatedAt'] as Timestamp).toDate()
              : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'mime_type': mimeType,
      'size_in_bytes': sizeInBytes,
      'download_url': downloadUrl,
      'thumbnail_url': thumbnailUrl,
      'folder_id': folderId,
      'uploaded_by_id': uploadedById,
      'uploaded_by_name': uploadedByName,
      'permission': permission.name,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory DocumentModel.fromEntity(Document entity) {
    return DocumentModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      mimeType: entity.mimeType,
      sizeInBytes: entity.sizeInBytes,
      downloadUrl: entity.downloadUrl,
      thumbnailUrl: entity.thumbnailUrl,
      folderId: entity.folderId,
      uploadedById: entity.uploadedById,
      uploadedByName: entity.uploadedByName,
      permission: entity.permission,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
