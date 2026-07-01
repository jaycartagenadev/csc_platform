import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/document.dart';
import '../../domain/entities/folder.dart';

/// Folder model with Firestore serialization
class FolderModel extends Folder {
  const FolderModel({
    required super.id,
    required super.name,
    super.description,
    super.parentId,
    required super.permission,
    super.documentCount,
    super.subfolderCount,
    required super.createdAt,
    required super.updatedAt,
  });

  /// Create a FolderModel from a Firestore document snapshot
  factory FolderModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return FolderModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      description: data['description'] as String?,
      parentId: data['parentId'] as String? ?? data['parent_id'] as String?,
      permission: DocumentPermission.fromString(
        data['permission'] as String? ?? 'students',
      ),
      documentCount: data['documentCount'] as int? ?? data['document_count'] as int? ?? 0,
      subfolderCount: data['subfolderCount'] as int? ?? data['subfolder_count'] as int? ?? 0,
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  factory FolderModel.fromJson(Map<String, dynamic> json) {
    return FolderModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      parentId: json['parent_id'] as String? ?? json['parentId'] as String?,
      permission: DocumentPermission.fromString(
        json['permission'] as String? ?? 'students',
      ),
      documentCount: json['document_count'] as int? ?? json['documentCount'] as int? ?? 0,
      subfolderCount: json['subfolder_count'] as int? ?? json['subfolderCount'] as int? ?? 0,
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
      'parent_id': parentId,
      'permission': permission.name,
      'document_count': documentCount,
      'subfolder_count': subfolderCount,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory FolderModel.fromEntity(Folder entity) {
    return FolderModel(
      id: entity.id,
      name: entity.name,
      description: entity.description,
      parentId: entity.parentId,
      permission: entity.permission,
      documentCount: entity.documentCount,
      subfolderCount: entity.subfolderCount,
      createdAt: entity.createdAt,
      updatedAt: entity.updatedAt,
    );
  }
}
