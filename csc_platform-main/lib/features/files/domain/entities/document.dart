import 'package:equatable/equatable.dart';

/// Document/File entity
class Document extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String mimeType;
  final int sizeInBytes;
  final String downloadUrl;
  final String? thumbnailUrl;
  final String? folderId;
  final String uploadedById;
  final String uploadedByName;
  final DocumentPermission permission;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Document({
    required this.id,
    required this.name,
    this.description,
    required this.mimeType,
    required this.sizeInBytes,
    required this.downloadUrl,
    this.thumbnailUrl,
    this.folderId,
    required this.uploadedById,
    required this.uploadedByName,
    required this.permission,
    required this.createdAt,
    required this.updatedAt,
  });

  String get sizeFormatted {
    if (sizeInBytes < 1024) return '$sizeInBytes B';
    if (sizeInBytes < 1024 * 1024) {
      return '${(sizeInBytes / 1024).toStringAsFixed(1)} KB';
    }
    if (sizeInBytes < 1024 * 1024 * 1024) {
      return '${(sizeInBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(sizeInBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String get extension => name.contains('.') ? name.split('.').last : '';

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType == 'application/pdf';
  bool get isDocument =>
      mimeType.contains('document') ||
      mimeType.contains('word') ||
      mimeType.contains('text');

  @override
  List<Object?> get props => [
        id,
        name,
        description,
        mimeType,
        sizeInBytes,
        downloadUrl,
        thumbnailUrl,
        folderId,
        uploadedById,
        uploadedByName,
        permission,
        createdAt,
        updatedAt,
      ];
}

/// Document permission enum
enum DocumentPermission {
  public,
  students,
  officers,
  admins;

  static DocumentPermission fromString(String value) {
    switch (value.toLowerCase()) {
      case 'public':
        return DocumentPermission.public;
      case 'students':
        return DocumentPermission.students;
      case 'officers':
        return DocumentPermission.officers;
      case 'admins':
        return DocumentPermission.admins;
      default:
        return DocumentPermission.students;
    }
  }

  String get displayName {
    switch (this) {
      case DocumentPermission.public:
        return 'Public';
      case DocumentPermission.students:
        return 'Students';
      case DocumentPermission.officers:
        return 'Officers';
      case DocumentPermission.admins:
        return 'Admins';
    }
  }
}
